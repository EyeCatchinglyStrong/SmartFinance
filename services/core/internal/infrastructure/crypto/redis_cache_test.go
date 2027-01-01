package crypto_test

import (
	"context"
	"errors"
	"testing"
	"time"

	goredis "github.com/redis/go-redis/v9"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

type fakeCacheRedis struct {
	goredis.Cmdable
	data map[string]string
	ttl  map[string]time.Duration
	err  error
}

func (f *fakeCacheRedis) Get(_ context.Context, key string) *goredis.StringCmd {
	if f.err != nil {
		return goredis.NewStringResult("", f.err)
	}
	if v, ok := f.data[key]; ok {
		return goredis.NewStringResult(v, nil)
	}
	return goredis.NewStringResult("", goredis.Nil)
}

func (f *fakeCacheRedis) Set(_ context.Context, key string, value any, ttl time.Duration) *goredis.StatusCmd {
	if f.err != nil {
		return goredis.NewStatusResult("", f.err)
	}
	f.data[key], f.ttl[key] = string(value.([]byte)), ttl
	return goredis.NewStatusResult("OK", nil)
}

func TestRedisCryptoCache_FreshThenStale(t *testing.T) {
	ctx := context.Background()
	rdb := &fakeCacheRedis{data: map[string]string{}, ttl: map[string]time.Duration{}}
	cache := crypto.NewRedisCryptoCache(rdb)

	if got, _, err := cache.GetBalance(ctx, "k"); got != nil || err != nil {
		t.Fatalf("miss = %+v, %v", got, err)
	}
	if got, _, err := cache.GetPrices(ctx); got != nil || err != nil {
		t.Fatalf("miss = %+v, %v", got, err)
	}

	bal := &ports.WalletBalanceResult{Status: "ok"}
	if err := cache.SetBalance(ctx, "k", bal, 5*time.Minute, 24*time.Hour); err != nil {
		t.Fatalf("SetBalance: %v", err)
	}
	if rdb.ttl["crypto:bal:k"] != 24*time.Hour {
		t.Errorf("ttl = %v, want the stale window", rdb.ttl["crypto:bal:k"])
	}
	if got, stale, err := cache.GetBalance(ctx, "k"); err != nil || stale || got == nil || got.Status != "ok" || got.IsStale {
		t.Fatalf("fresh = %+v, %v, %v", got, stale, err)
	}

	// A fresh window of zero is stale at once but still served.
	if err := cache.SetPrices(ctx, &ports.PricesResult{USDTIRRMinor: "1000000"}, 0, time.Hour); err != nil {
		t.Fatalf("SetPrices: %v", err)
	}
	if got, stale, err := cache.GetPrices(ctx); err != nil || !stale || got == nil || !got.IsStale || got.USDTIRRMinor != "1000000" {
		t.Fatalf("stale = %+v, %v, %v", got, stale, err)
	}
}

func TestRedisCryptoCache_ErrorsAndCoalescing(t *testing.T) {
	ctx := context.Background()
	cache := crypto.NewRedisCryptoCache(&fakeCacheRedis{err: errors.New("down")})

	if got, _, err := cache.GetBalance(ctx, "k"); got != nil || err == nil {
		t.Errorf("GetBalance with redis down = %+v, %v", got, err)
	}
	if err := cache.SetPrices(ctx, &ports.PricesResult{}, time.Minute, time.Hour); err == nil {
		t.Error("SetPrices with redis down: no error")
	}

	bal, err := cache.DoBalance(ctx, "k", func() (*ports.WalletBalanceResult, error) {
		return &ports.WalletBalanceResult{Status: "ok"}, nil
	})
	if err != nil || bal.Status != "ok" {
		t.Errorf("DoBalance = %+v, %v", bal, err)
	}
	if _, err := cache.DoPrices(ctx, func() (*ports.PricesResult, error) { return nil, errors.New("provider") }); err == nil {
		t.Error("DoPrices: error not passed on")
	}
}

func TestRedisDeviceRateLimiter_FallsBackToMemory(t *testing.T) {
	rdb := goredis.NewClient(&goredis.Options{Addr: "127.0.0.1:1", MaxRetries: -1, DialTimeout: 50 * time.Millisecond})
	t.Cleanup(func() { _ = rdb.Close() })
	limiter := crypto.NewRedisDeviceRateLimiter(rdb)

	for i := range 30 {
		if ok, _ := limiter.AllowBalances("d"); !ok {
			t.Fatalf("request %d refused", i+1)
		}
	}
	if ok, wait := limiter.AllowBalances("d"); ok || wait <= 0 {
		t.Errorf("31st balances request = %v, %v", ok, wait)
	}
	if ok, _ := limiter.AllowPrices("d"); !ok {
		t.Error("prices have their own bucket")
	}
}
