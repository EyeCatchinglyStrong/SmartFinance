package cache

import (
	"context"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/stretchr/testify/require"
)

func TestCatalogCache_HitMissInvalidationAndETag(t *testing.T) {
	cc := NewCatalogCache(NewInMemoryKVStore(), time.Minute)
	var loads atomic.Int32
	loader := func(context.Context) ([]byte, error) {
		loads.Add(1)
		return []byte(`{"version":3,"templates":[]}`), nil
	}

	// Miss -> loads once
	p1, err := cc.GetOrLoad(context.Background(), "templates", 3, loader)
	require.NoError(t, err)
	require.Equal(t, int32(1), loads.Load())
	require.True(t, ETagMatches(p1.ETag, p1.ETag))
	require.False(t, ETagMatches(`"other"`, p1.ETag))

	// Hit -> does not call loader
	p2, err := cc.GetOrLoad(context.Background(), "templates", 3, loader)
	require.NoError(t, err)
	require.Equal(t, int32(1), loads.Load())
	require.Equal(t, p1.ETag, p2.ETag)

	// Invalidate on publish -> next call reloads
	require.NoError(t, cc.InvalidateVersion(context.Background(), 3))
	_, err = cc.GetOrLoad(context.Background(), "templates", 3, loader)
	require.NoError(t, err)
	require.Equal(t, int32(2), loads.Load())
}

func TestCatalogCache_SingleflightCollapses100ConcurrentMisses(t *testing.T) {
	cc := NewCatalogCache(NewInMemoryKVStore(), time.Minute)
	var loads atomic.Int32
	loader := func(context.Context) ([]byte, error) {
		loads.Add(1)
		time.Sleep(25 * time.Millisecond)
		return []byte(`{"taxonomy":[]}`), nil
	}

	const workers = 100
	var wg sync.WaitGroup
	wg.Add(workers)
	for i := 0; i < workers; i++ {
		go func() {
			defer wg.Done()
			p, err := cc.GetOrLoad(context.Background(), "taxonomy", 1, loader)
			require.NoError(t, err)
			require.NotEmpty(t, p.Body)
		}()
	}
	wg.Wait()
	require.Equal(t, int32(1), loads.Load())
}

func TestCatalogCache_LoadReturnsBodyAndETagAndCaches(t *testing.T) {
	c := NewCatalogCache(NewInMemoryKVStore(), time.Minute)
	loads := 0
	load := func(context.Context) ([]byte, error) { loads++; return []byte(`{"v":1}`), nil }

	body, etag, err := c.Load(context.Background(), "taxonomy", 1, load)
	if err != nil || string(body) != `{"v":1}` || etag != ComputeETag(body) {
		t.Fatalf("Load = %s, %q, %v", body, etag, err)
	}
	if _, again, _ := c.Load(context.Background(), "taxonomy", 1, load); again != etag || loads != 1 {
		t.Errorf("second Load etag = %q, loads = %d, want a cache hit", again, loads)
	}
}
