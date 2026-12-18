package redisstore

import (
	"context"
	"errors"
	"strconv"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

type fakeRedis struct {
	mu   sync.Mutex
	data map[string]map[string]string
	ttls map[string]time.Duration
}

func newFakeRedis() *fakeRedis {
	return &fakeRedis{
		data: make(map[string]map[string]string),
		ttls: make(map[string]time.Duration),
	}
}

func (f *fakeRedis) HGetAll(ctx context.Context, key string) *redis.MapStringStringCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	cp := make(map[string]string)
	for k, v := range f.data[key] {
		cp[k] = v
	}
	return redis.NewMapStringStringResult(cp, nil)
}

func (f *fakeRedis) HSet(ctx context.Context, key string, values ...any) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.data[key] == nil {
		f.data[key] = make(map[string]string)
	}
	var added int64
	if len(values) == 1 {
		if m, ok := values[0].(map[string]any); ok {
			for k, v := range m {
				f.data[key][k] = stringify(v)
				added++
			}
			return redis.NewIntResult(added, nil)
		}
	}
	for i := 0; i+1 < len(values); i += 2 {
		k := stringify(values[i])
		v := stringify(values[i+1])
		f.data[key][k] = v
		added++
	}
	return redis.NewIntResult(added, nil)
}

func (f *fakeRedis) HSetNX(_ context.Context, key, field string, value any) *redis.BoolCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.data[key] == nil {
		f.data[key] = make(map[string]string)
	}
	if _, exists := f.data[key][field]; exists {
		return redis.NewBoolResult(false, nil)
	}
	f.data[key][field] = stringify(value)
	return redis.NewBoolResult(true, nil)
}

func (f *fakeRedis) HIncrBy(ctx context.Context, key, field string, incr int64) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.data[key] == nil {
		f.data[key] = make(map[string]string)
	}
	cur, _ := strconv.ParseInt(f.data[key][field], 10, 64)
	cur += incr
	f.data[key][field] = strconv.FormatInt(cur, 10)
	return redis.NewIntResult(cur, nil)
}

func (f *fakeRedis) Expire(ctx context.Context, key string, expiration time.Duration) *redis.BoolCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.ttls[key] = expiration
	return redis.NewBoolResult(true, nil)
}

func (f *fakeRedis) Del(ctx context.Context, keys ...string) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	var n int64
	for _, k := range keys {
		if _, ok := f.data[k]; ok {
			delete(f.data, k)
			delete(f.ttls, k)
			n++
		}
	}
	return redis.NewIntResult(n, nil)
}

func stringify(v any) string {
	switch x := v.(type) {
	case string:
		return x
	case int:
		return strconv.Itoa(x)
	case int64:
		return strconv.FormatInt(x, 10)
	default:
		return ""
	}
}

func TestNewStore_ValidatesKeys(t *testing.T) {
	rdb := newFakeRedis()
	if _, err := NewStore(nil, []byte("0123456789abcdef"), []byte("0123456789abcdef")); err == nil {
		t.Fatal("expected error for nil redis client")
	}
	if _, err := NewStore(rdb, []byte("short"), []byte("0123456789abcdef")); err == nil {
		t.Fatal("expected error for short pepper")
	}
	if _, err := NewStore(rdb, []byte("0123456789abcdef"), []byte("short")); err == nil {
		t.Fatal("expected error for short otp key")
	}
}

func TestStore_SaveVerifyCooldownBurnAndPrivacy(t *testing.T) {
	rdb := newFakeRedis()
	pepper := []byte("0123456789abcdef0123456789abcdef")
	otpKey := []byte("fedcba9876543210fedcba9876543210")

	store, err := NewStore(rdb, pepper, otpKey)
	if err != nil {
		t.Fatalf("NewStore: %v", err)
	}

	ctx := context.Background()
	now := time.Date(2026, 12, 14, 16, 0, 0, 0, time.UTC)
	phone := "+989123456789"
	code := "54321"

	// 1. Save stores hashed OTP with 120s TTL and zero plaintext phone/code in Redis.
	if err := store.Save(ctx, phone, "sms", code, 120*time.Second, 60*time.Second, now); err != nil {
		t.Fatalf("Save: %v", err)
	}
	if len(rdb.data) != 1 {
		t.Fatalf("expected 1 redis key, got %d", len(rdb.data))
	}
	for k, fields := range rdb.data {
		if !strings.HasPrefix(k, "otp:") {
			t.Fatalf("expected otp: key prefix, got %q", k)
		}
		if strings.Contains(k, "9123456789") {
			t.Fatalf("raw phone leaked into redis key: %q", k)
		}
		if rdb.ttls[k] != 120*time.Second {
			t.Fatalf("expected 120s TTL, got %v", rdb.ttls[k])
		}
		for fk, fv := range fields {
			if strings.Contains(fv, "9123456789") || strings.Contains(fv, code) {
				t.Fatalf("raw phone or plaintext OTP code leaked into redis field %s=%q", fk, fv)
			}
		}
	}

	// 2. Resend within 60s cooldown returns ErrOTPResendTooSoon.
	if err := store.Save(ctx, phone, "sms", "99999", 120*time.Second, 60*time.Second, now.Add(30*time.Second)); !errors.Is(err, ports.ErrOTPResendTooSoon) {
		t.Fatalf("expected ErrOTPResendTooSoon, got %v", err)
	}

	// 3. Wrong code decrements remaining attempts.
	err = store.Verify(ctx, phone, "00000", 5, now.Add(10*time.Second))
	var inv *ports.InvalidOTPError
	if !errors.As(err, &inv) || inv.RemainingAttempts != 4 {
		t.Fatalf("expected InvalidOTPError(4), got %v", err)
	}

	// 4. Correct code succeeds and deletes key from Redis.
	if err := store.Verify(ctx, phone, code, 5, now.Add(20*time.Second)); err != nil {
		t.Fatalf("Verify valid code: %v", err)
	}
	if len(rdb.data) != 0 {
		t.Fatalf("expected redis key deleted after verify, got %d", len(rdb.data))
	}

	// 5. Re-using the same code fails with ErrOTPExpiredOrBurned.
	if err := store.Verify(ctx, phone, code, 5, now.Add(21*time.Second)); !errors.Is(err, ports.ErrOTPExpiredOrBurned) {
		t.Fatalf("expected ErrOTPExpiredOrBurned on replay, got %v", err)
	}

	// 6. 5 wrong attempts burns the key.
	if err := store.Save(ctx, phone, "bale", "77777", 120*time.Second, 60*time.Second, now.Add(2*time.Minute)); err != nil {
		t.Fatalf("Save second: %v", err)
	}
	for i := 1; i <= 4; i++ {
		err = store.Verify(ctx, phone, "11111", 5, now.Add(2*time.Minute))
		if !errors.As(err, &inv) || inv.RemainingAttempts != 5-i {
			t.Fatalf("attempt %d: expected remaining=%d, got %v", i, 5-i, err)
		}
	}
	if err := store.Verify(ctx, phone, "11111", 5, now.Add(2*time.Minute)); !errors.Is(err, ports.ErrOTPExpiredOrBurned) {
		t.Fatalf("expected ErrOTPExpiredOrBurned on 5th wrong attempt, got %v", err)
	}
	if len(rdb.data) != 0 {
		t.Fatalf("expected redis key deleted after burn, got %d", len(rdb.data))
	}

	// 7. Delete refunds cooldown immediately.
	if err := store.Save(ctx, phone, "sms", "12345", 120*time.Second, 60*time.Second, now.Add(5*time.Minute)); err != nil {
		t.Fatalf("Save third: %v", err)
	}
	if err := store.Delete(ctx, phone); err != nil {
		t.Fatalf("Delete: %v", err)
	}
	if err := store.Save(ctx, phone, "sms", "23456", 120*time.Second, 60*time.Second, now.Add(5*time.Minute)); err != nil {
		t.Fatalf("Save after Delete: %v", err)
	}
}

func TestStore_ConcurrentVerifySingleUse(t *testing.T) {
	rdb := newFakeRedis()
	pepper := []byte("0123456789abcdef0123456789abcdef")
	otpKey := []byte("fedcba9876543210fedcba9876543210")

	store, err := NewStore(rdb, pepper, otpKey)
	if err != nil {
		t.Fatalf("NewStore: %v", err)
	}

	ctx := context.Background()
	now := time.Date(2026, 12, 14, 16, 0, 0, 0, time.UTC)
	phone := "+989123456789"
	code := "54321"
	if err := store.Save(ctx, phone, "sms", code, 120*time.Second, 60*time.Second, now); err != nil {
		t.Fatalf("Save: %v", err)
	}

	const workers = 8
	errs := make([]error, workers)
	var wg sync.WaitGroup
	start := make(chan struct{})
	for i := 0; i < workers; i++ {
		wg.Add(1)
		go func(idx int) {
			defer wg.Done()
			<-start
			errs[idx] = store.Verify(ctx, phone, code, 5, now.Add(time.Second))
		}(i)
	}
	close(start)
	wg.Wait()

	var successes int
	for _, e := range errs {
		if e == nil {
			successes++
		} else if !errors.Is(e, ports.ErrOTPExpiredOrBurned) {
			t.Fatalf("unexpected error: %v", e)
		}
	}
	if successes != 1 {
		t.Fatalf("expected exactly 1 successful OTP verification, got %d", successes)
	}
}
