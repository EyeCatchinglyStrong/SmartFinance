package ratelimit

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/redis/go-redis/v9"
	"github.com/stretchr/testify/require"
)

type fakeRedisQuotaClient struct {
	mu     sync.Mutex
	counts map[string]int64
	ttl    map[string]time.Duration
}

func newFakeRedisQuotaClient() *fakeRedisQuotaClient {
	return &fakeRedisQuotaClient{
		counts: make(map[string]int64),
		ttl:    make(map[string]time.Duration),
	}
}

func (f *fakeRedisQuotaClient) IncrBy(ctx context.Context, key string, value int64) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.counts[key] += value
	return redis.NewIntResult(f.counts[key], nil)
}

func (f *fakeRedisQuotaClient) DecrBy(ctx context.Context, key string, value int64) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.counts[key] -= value
	return redis.NewIntResult(f.counts[key], nil)
}

func (f *fakeRedisQuotaClient) Expire(ctx context.Context, key string, expiration time.Duration) *redis.BoolCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.ttl[key] = expiration
	return redis.NewBoolResult(true, nil)
}

func (f *fakeRedisQuotaClient) Exists(_ context.Context, keys ...string) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	var n int64
	for _, k := range keys {
		if _, ok := f.counts[k]; ok {
			n++
		}
	}
	return redis.NewIntResult(n, nil)
}

func (f *fakeRedisQuotaClient) Set(_ context.Context, key string, value any, expiration time.Duration) *redis.StatusCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.counts[key] = 0
	f.ttl[key] = expiration
	return redis.NewStatusResult("OK", nil)
}

func TestRedisSkeletonQuotaStore(t *testing.T) {
	ctx := context.Background()
	rdb := newFakeRedisQuotaClient()
	store := NewRedisSkeletonQuotaStore(rdb)

	ok, err := store.Reserve(ctx, "dev-1", "2026-12-16", 15, 20)
	require.NoError(t, err)
	require.True(t, ok)

	// Exceeding limit rolls back the increment and returns false.
	ok, err = store.Reserve(ctx, "dev-1", "2026-12-16", 6, 20)
	require.NoError(t, err)
	require.False(t, ok)

	// Remaining 5 still fits because the failed reservation was rolled back.
	ok, err = store.Reserve(ctx, "dev-1", "2026-12-16", 5, 20)
	require.NoError(t, err)
	require.True(t, ok)

	// Release refunds quota (e.g., when AI forwarder fails).
	require.NoError(t, store.Release(ctx, "dev-1", "2026-12-16", 5))
	ok, err = store.Reserve(ctx, "dev-1", "2026-12-16", 5, 20)
	require.NoError(t, err)
	require.True(t, ok)

	// Different day has its own bucket.
	ok, err = store.Reserve(ctx, "dev-1", "2026-12-17", 20, 20)
	require.NoError(t, err)
	require.True(t, ok)

	// Releasing a non-existent (expired) key does not create a negative counter.
	require.NoError(t, store.Release(ctx, "dev-expired", "2026-12-15", 5))
	_, exists := rdb.counts[skeletonQuotaKey("dev-expired", "2026-12-15")]
	require.False(t, exists)
}
