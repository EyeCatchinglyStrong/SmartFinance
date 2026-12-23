package crypto

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	goredis "github.com/redis/go-redis/v9"
	"golang.org/x/sync/singleflight"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

const (
	redisBalancePrefix = "crypto:bal:"
	redisPricesKey     = "crypto:prices"
)

// redisCacheEntry is one cached value. Redis drops the key when the stale
// window ends; FreshUntil marks where fresh turns into stale.
type redisCacheEntry[T any] struct {
	FreshUntil time.Time `json:"fresh_until"`
	Value      T         `json:"value"`
}

// RedisCryptoCache implements ports.CryptoCache in Redis, so cached balances
// and prices survive restarts and are shared by every core-api replica
// (TD-002). Balance keys are sha256(network:address); no address is stored
// (INV-8). Request coalescing stays per process.
type RedisCryptoCache struct {
	rdb     goredis.Cmdable
	sfGroup singleflight.Group
	now     func() time.Time
}

// NewRedisCryptoCache creates a RedisCryptoCache.
func NewRedisCryptoCache(rdb goredis.Cmdable) *RedisCryptoCache {
	return &RedisCryptoCache{rdb: rdb, now: time.Now}
}

var _ ports.CryptoCache = (*RedisCryptoCache)(nil)

func readEntry[T any](ctx context.Context, c *RedisCryptoCache, key string) (*T, bool, error) {
	b, err := c.rdb.Get(ctx, key).Bytes()
	if errors.Is(err, goredis.Nil) {
		return nil, false, nil
	}
	if err != nil {
		return nil, false, fmt.Errorf("redis get: %w", err)
	}
	var e redisCacheEntry[T]
	if err := json.Unmarshal(b, &e); err != nil {
		return nil, false, fmt.Errorf("decode cache entry: %w", err)
	}
	return &e.Value, !c.now().Before(e.FreshUntil), nil
}

func writeEntry[T any](ctx context.Context, c *RedisCryptoCache, key string, v T, freshTTL, staleTTL time.Duration) error {
	b, err := json.Marshal(redisCacheEntry[T]{FreshUntil: c.now().Add(freshTTL), Value: v})
	if err != nil {
		return fmt.Errorf("encode cache entry: %w", err)
	}
	if err := c.rdb.Set(ctx, key, b, max(freshTTL, staleTTL)).Err(); err != nil {
		return fmt.Errorf("redis set: %w", err)
	}
	return nil
}

// GetBalance returns the cached balance and whether it is stale, or nil.
func (c *RedisCryptoCache) GetBalance(ctx context.Context, cacheKey string) (*ports.WalletBalanceResult, bool, error) {
	res, stale, err := readEntry[ports.WalletBalanceResult](ctx, c, redisBalancePrefix+cacheKey)
	if res != nil {
		res.IsStale = stale
	}
	return res, stale, err
}

// SetBalance stores a balance.
func (c *RedisCryptoCache) SetBalance(ctx context.Context, cacheKey string, result *ports.WalletBalanceResult, freshTTL, staleTTL time.Duration) error {
	return writeEntry(ctx, c, redisBalancePrefix+cacheKey, *result, freshTTL, staleTTL)
}

// GetPrices returns the cached prices and whether they are stale, or nil.
func (c *RedisCryptoCache) GetPrices(ctx context.Context) (*ports.PricesResult, bool, error) {
	res, stale, err := readEntry[ports.PricesResult](ctx, c, redisPricesKey)
	if res != nil {
		res.IsStale = stale
	}
	return res, stale, err
}

// SetPrices stores the prices.
func (c *RedisCryptoCache) SetPrices(ctx context.Context, result *ports.PricesResult, freshTTL, staleTTL time.Duration) error {
	return writeEntry(ctx, c, redisPricesKey, *result, freshTTL, staleTTL)
}

// DoBalance coalesces in-flight balance requests for one key.
func (c *RedisCryptoCache) DoBalance(_ context.Context, cacheKey string, fn func() (*ports.WalletBalanceResult, error)) (*ports.WalletBalanceResult, error) {
	val, err, _ := c.sfGroup.Do(cacheKey, func() (any, error) { return fn() })
	if err != nil {
		return nil, err
	}
	return val.(*ports.WalletBalanceResult), nil
}

// DoPrices coalesces in-flight price requests.
func (c *RedisCryptoCache) DoPrices(_ context.Context, fn func() (*ports.PricesResult, error)) (*ports.PricesResult, error) {
	val, err, _ := c.sfGroup.Do("prices_fetch", func() (any, error) { return fn() })
	if err != nil {
		return nil, err
	}
	return val.(*ports.PricesResult), nil
}
