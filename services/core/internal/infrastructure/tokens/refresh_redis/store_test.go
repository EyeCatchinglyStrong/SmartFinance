package refresh_redis_test

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/redis/go-redis/v9"
	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/refresh_redis"
)

type fakeRedisHashClient struct {
	mu     sync.Mutex
	hashes map[string]map[string]string
	kv     map[string]string
}

func newFakeRedisHashClient() *fakeRedisHashClient {
	return &fakeRedisHashClient{
		hashes: make(map[string]map[string]string),
		kv:     make(map[string]string),
	}
}

func (f *fakeRedisHashClient) HGetAll(_ context.Context, key string) *redis.MapStringStringCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	src := f.hashes[key]
	cp := make(map[string]string, len(src))
	for k, v := range src {
		cp[k] = v
	}
	return redis.NewMapStringStringResult(cp, nil)
}

func (f *fakeRedisHashClient) HSet(_ context.Context, key string, values ...any) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	m, ok := f.hashes[key]
	if !ok {
		m = make(map[string]string)
		f.hashes[key] = m
	}
	for i := 0; i+1 < len(values); i += 2 {
		k := values[i].(string)
		v := values[i+1].(string)
		m[k] = v
	}
	return redis.NewIntResult(int64(len(values)/2), nil)
}

func (f *fakeRedisHashClient) Expire(_ context.Context, _ string, _ time.Duration) *redis.BoolCmd {
	return redis.NewBoolResult(true, nil)
}

func (f *fakeRedisHashClient) Set(_ context.Context, key string, value any, _ time.Duration) *redis.StatusCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.kv[key] = value.(string)
	return redis.NewStatusResult("OK", nil)
}

func (f *fakeRedisHashClient) Exists(_ context.Context, keys ...string) *redis.IntCmd {
	f.mu.Lock()
	defer f.mu.Unlock()
	var n int64
	for _, k := range keys {
		if _, ok := f.kv[k]; ok {
			n++
		}
	}
	return redis.NewIntResult(n, nil)
}

func TestRefreshStore_RotateGraceAndReuseRevocation(t *testing.T) {
	ctx := context.Background()
	rdb := newFakeRedisHashClient()
	store, err := refresh_redis.NewStore(rdb)
	require.NoError(t, err)

	now := time.Date(2026, 12, 16, 12, 0, 0, 0, time.UTC)
	ttl := 30 * 24 * time.Hour

	require.NoError(t, store.Issue(ctx, "dev-1", "", "fam-1", "tok-1", ttl, now))

	// First rotation succeeds.
	res1, err := store.Rotate(ctx, "tok-1", "tok-2", ttl, now.Add(1*time.Minute))
	require.NoError(t, err)
	require.Equal(t, "dev-1", res1.DeviceID)
	require.Equal(t, "fam-1", res1.FamilyID)
	require.Equal(t, "tok-2", res1.NextToken)
	require.False(t, res1.GraceHit)

	// Concurrent retry within 10s grace window returns the same next token without revoking.
	resGrace, err := store.Rotate(ctx, "tok-1", "tok-ignored", ttl, now.Add(1*time.Minute+5*time.Second))
	require.NoError(t, err)
	require.True(t, resGrace.GraceHit)
	require.Equal(t, "tok-2", resGrace.NextToken)

	// Reuse after 10s grace window revokes the entire family.
	_, err = store.Rotate(ctx, "tok-1", "tok-3", ttl, now.Add(1*time.Minute+15*time.Second))
	require.ErrorIs(t, err, refresh_redis.ErrTokenReuse)

	// Subsequent use of tok-2 is rejected because fam-1 is revoked.
	_, err = store.Rotate(ctx, "tok-2", "tok-4", ttl, now.Add(1*time.Minute+16*time.Second))
	require.ErrorIs(t, err, refresh_redis.ErrTokenRevoked)

	// Explicit RevokeFamily blocks another family.
	require.NoError(t, store.Issue(ctx, "dev-2", "usr-2", "fam-2", "tok-a", ttl, now))
	require.NoError(t, store.RevokeFamily(ctx, "fam-2", ttl))
	_, err = store.Rotate(ctx, "tok-a", "tok-b", ttl, now.Add(time.Second))
	require.ErrorIs(t, err, refresh_redis.ErrTokenRevoked)
}
