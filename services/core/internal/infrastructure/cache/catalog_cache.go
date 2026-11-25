package cache

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"strings"
	"sync"
	"time"

	"golang.org/x/sync/singleflight"
)

// KVStore abstracts Redis get/set/del operations for testability and decoupling.
type KVStore interface {
	Get(ctx context.Context, key string) ([]byte, bool, error)
	Set(ctx context.Context, key string, value []byte, ttl time.Duration) error
	Del(ctx context.Context, keys ...string) error
}

// InMemoryKVStore is a thread-safe KVStore for unit tests and single-node fallback.
type InMemoryKVStore struct {
	mu    sync.Mutex
	items map[string]kvEntry
}

type kvEntry struct {
	val       []byte
	expiresAt time.Time
}

func NewInMemoryKVStore() *InMemoryKVStore {
	return &InMemoryKVStore{items: make(map[string]kvEntry)}
}

func (s *InMemoryKVStore) Get(_ context.Context, key string) ([]byte, bool, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	e, ok := s.items[key]
	if !ok {
		return nil, false, nil
	}
	if !e.expiresAt.IsZero() && time.Now().After(e.expiresAt) {
		delete(s.items, key)
		return nil, false, nil
	}
	return append([]byte(nil), e.val...), true, nil
}

func (s *InMemoryKVStore) Set(_ context.Context, key string, value []byte, ttl time.Duration) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	var exp time.Time
	if ttl > 0 {
		exp = time.Now().Add(ttl)
	}
	s.items[key] = kvEntry{val: append([]byte(nil), value...), expiresAt: exp}
	return nil
}

func (s *InMemoryKVStore) Del(_ context.Context, keys ...string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, k := range keys {
		delete(s.items, k)
	}
	return nil
}

// CachedPayload holds cached response bytes and its weak/strong ETag.
type CachedPayload struct {
	Body []byte
	ETag string
}

// CatalogCache implements Redis cache-aside + singleflight + ETag matching for catalog GETs.
type CatalogCache struct {
	store KVStore
	ttl   time.Duration
	group singleflight.Group
}

func NewCatalogCache(store KVStore, ttl time.Duration) *CatalogCache {
	if store == nil {
		store = NewInMemoryKVStore()
	}
	if ttl <= 0 {
		ttl = 5 * time.Minute
	}
	return &CatalogCache{store: store, ttl: ttl}
}

func catalogKey(kind string, version int) string {
	return fmt.Sprintf("catalog:%s:v%d", kind, version)
}

// ComputeETag computes a strong quoted SHA-256 ETag for payload bytes.
func ComputeETag(data []byte) string {
	sum := sha256.Sum256(data)
	return `"` + hex.EncodeToString(sum[:16]) + `"`
}

// ETagMatches checks whether If-None-Match header matches etag.
func ETagMatches(ifNoneMatch, etag string) bool {
	h := strings.TrimSpace(ifNoneMatch)
	if h == "" || etag == "" {
		return false
	}
	if h == "*" {
		return true
	}
	for _, part := range strings.Split(h, ",") {
		p := strings.TrimSpace(part)
		p = strings.TrimPrefix(p, "W/")
		if p == etag || p == strings.TrimPrefix(etag, "W/") {
			return true
		}
	}
	return false
}

// GetOrLoad fetches kind (templates|taxonomy) for bundleVersion using cache-aside + singleflight.
func (c *CatalogCache) GetOrLoad(ctx context.Context, kind string, bundleVersion int, loader func(context.Context) ([]byte, error)) (CachedPayload, error) {
	key := catalogKey(kind, bundleVersion)
	if raw, ok, err := c.store.Get(ctx, key); err == nil && ok {
		return CachedPayload{Body: raw, ETag: ComputeETag(raw)}, nil
	}

	v, err, _ := c.group.Do(key, func() (any, error) {
		if raw, ok, err := c.store.Get(ctx, key); err == nil && ok {
			return CachedPayload{Body: raw, ETag: ComputeETag(raw)}, nil
		}
		raw, err := loader(ctx)
		if err != nil {
			return nil, err
		}
		_ = c.store.Set(ctx, key, raw, c.ttl)
		return CachedPayload{Body: raw, ETag: ComputeETag(raw)}, nil
	})
	if err != nil {
		return CachedPayload{}, err
	}
	return v.(CachedPayload), nil
}

// Load is GetOrLoad for callers that only need the bytes and their ETag. It is
// what the catalog use cases depend on.
func (c *CatalogCache) Load(ctx context.Context, kind string, version int, load func(context.Context) ([]byte, error)) ([]byte, string, error) {
	p, err := c.GetOrLoad(ctx, kind, version, load)
	if err != nil {
		return nil, "", err
	}
	return p.Body, p.ETag, nil
}

// InvalidateVersion deletes cached catalog keys for a bundle version (called on publish).
func (c *CatalogCache) InvalidateVersion(ctx context.Context, bundleVersion int) error {
	return c.store.Del(ctx, catalogKey("templates", bundleVersion), catalogKey("taxonomy", bundleVersion))
}
