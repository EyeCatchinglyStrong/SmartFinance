package cache

import (
	"context"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const DefaultSummaryTTL = 60 * time.Second

// SummaryCache caches GET /v1/dashboard/summary payloads per user+month with a 60s TTL.
type SummaryCache struct {
	store KVStore
	ttl   time.Duration
}

func NewSummaryCache(store KVStore, ttl time.Duration) *SummaryCache {
	if store == nil {
		store = NewInMemoryKVStore()
	}
	if ttl <= 0 {
		ttl = DefaultSummaryTTL
	}
	return &SummaryCache{store: store, ttl: ttl}
}

func summaryKey(userID uuidv7.UUID, jMonth string) string {
	return fmt.Sprintf("summary:%s:%s", userID.String(), jMonth)
}

func (c *SummaryCache) GetOrLoad(ctx context.Context, userID uuidv7.UUID, jMonth string, loader func(context.Context) ([]byte, error)) ([]byte, error) {
	key := summaryKey(userID, jMonth)
	if raw, ok, err := c.store.Get(ctx, key); err == nil && ok {
		return raw, nil
	}
	raw, err := loader(ctx)
	if err != nil {
		return nil, err
	}
	_ = c.store.Set(ctx, key, raw, c.ttl)
	return raw, nil
}

// InvalidateMonth removes a cached monthly summary (called in sync push after-commit hook).
func (c *SummaryCache) InvalidateMonth(ctx context.Context, userID uuidv7.UUID, jMonth string) error {
	return c.store.Del(ctx, summaryKey(userID, jMonth))
}
