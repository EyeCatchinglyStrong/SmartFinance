package classify_test

import (
	"context"
	"os"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	goredis "github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	infraclassify "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// fakeIdemRedis implements the four commands the store uses, without expiry.
type fakeIdemRedis struct {
	goredis.Cmdable
	mu   sync.Mutex
	data map[string]string
}

func asString(v any) string {
	if b, ok := v.([]byte); ok {
		return string(b)
	}
	return v.(string)
}

func (f *fakeIdemRedis) SetNX(ctx context.Context, key string, value any, _ time.Duration) *goredis.BoolCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	_, taken := f.data[key]
	if !taken {
		f.data[key] = asString(value)
	}
	return goredis.NewBoolResult(!taken, nil)
}

func (f *fakeIdemRedis) Set(_ context.Context, key string, value any, _ time.Duration) *goredis.StatusCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.data[key] = asString(value)
	return goredis.NewStatusResult("OK", nil)
}

func (f *fakeIdemRedis) Get(_ context.Context, key string) *goredis.StringCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	if v, ok := f.data[key]; ok {
		return goredis.NewStringResult(v, nil)
	}
	return goredis.NewStringResult("", goredis.Nil)
}

// Eval stands in for the compare-and-delete release script.
func (f *fakeIdemRedis) Eval(_ context.Context, _ string, keys []string, args ...any) *goredis.Cmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.data[keys[0]] == asString(args[0]) {
		delete(f.data, keys[0])
	}
	return goredis.NewCmdResult(int64(1), nil)
}

func TestIdempotencyStores(t *testing.T) {
	stores := map[string]ports.IdempotencyStore{
		"memory":     infraclassify.NewMemoryIdempotencyStore(),
		"fake redis": infraclassify.NewRedisIdempotencyStore(&fakeIdemRedis{data: map[string]string{}}),
	}
	if url := os.Getenv("REDIS_URL"); url != "" {
		opts, err := goredis.ParseURL(url)
		if err != nil {
			t.Fatalf("REDIS_URL: %v", err)
		}
		rdb := goredis.NewClient(opts)
		t.Cleanup(func() { _ = rdb.Close() })
		stores["redis"] = infraclassify.NewRedisIdempotencyStore(rdb)
	}

	for name, s := range stores {
		t.Run(name, func(t *testing.T) {
			ctx := context.Background()
			dev := uuidv7.New().String()

			// Only one of many concurrent first attempts may do the work.
			var owners atomic.Int32
			var wg sync.WaitGroup
			var token atomic.Value
			for range 20 {
				wg.Add(1)
				go func() {
					defer wg.Done()
					rec, tok, err := s.Acquire(ctx, dev, "k", time.Minute)
					if err != nil || rec != nil {
						t.Errorf("acquire: %+v, %v", rec, err)
					}
					if tok != "" {
						owners.Add(1)
						token.Store(tok)
					}
				}()
			}
			wg.Wait()
			if owners.Load() != 1 {
				t.Fatalf("owners = %d, want 1", owners.Load())
			}

			// A stale token releases nothing; the owner's token frees the key.
			if err := s.Release(ctx, dev, "k", "not-the-token"); err != nil {
				t.Fatalf("release: %v", err)
			}
			if _, tok, _ := s.Acquire(ctx, dev, "k", time.Minute); tok != "" {
				t.Fatal("a stale token released the lock")
			}
			if err := s.Release(ctx, dev, "k", token.Load().(string)); err != nil {
				t.Fatalf("release: %v", err)
			}
			if _, tok, _ := s.Acquire(ctx, dev, "k", time.Minute); tok == "" {
				t.Fatal("key still locked after release")
			}

			want := ports.IdempotencyRecord{RequestHash: "h1", Body: []byte(`{"ok":true}`)}
			if err := s.Complete(ctx, dev, "k", want, time.Minute); err != nil {
				t.Fatalf("complete: %v", err)
			}
			rec, tok, err := s.Acquire(ctx, dev, "k", time.Minute)
			if err != nil || tok != "" || rec == nil || rec.RequestHash != "h1" || string(rec.Body) != `{"ok":true}` {
				t.Fatalf("after complete: %+v, %q, %v", rec, tok, err)
			}
		})
	}
}
