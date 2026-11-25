package crypto

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"slices"
	"sync"
	"time"

	"golang.org/x/sync/singleflight"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

const maxBalanceCacheEntries = 10000

// HashWalletKey computes sha256(network:address) hex string per INV-8 & research R2.
func HashWalletKey(network, address string) string {
	sum := sha256.Sum256([]byte(fmt.Sprintf("%s:%s", network, address)))
	return hex.EncodeToString(sum[:])
}

type cacheEntry[T any] struct {
	value     T
	expiresAt time.Time
}

// MemoryCryptoCache is an in-memory implementation of ports.CryptoCache with fresh/stale tiers and singleflight coalescing.
type MemoryCryptoCache struct {
	mu          sync.RWMutex
	freshBal    map[string]cacheEntry[*ports.WalletBalanceResult]
	staleBal    map[string]cacheEntry[*ports.WalletBalanceResult]
	freshPrices *cacheEntry[*ports.PricesResult]
	stalePrices *cacheEntry[*ports.PricesResult]
	sfGroup     singleflight.Group
}

// NewMemoryCryptoCache creates a new in-memory crypto cache.
func NewMemoryCryptoCache() *MemoryCryptoCache {
	return &MemoryCryptoCache{
		freshBal: make(map[string]cacheEntry[*ports.WalletBalanceResult]),
		staleBal: make(map[string]cacheEntry[*ports.WalletBalanceResult]),
	}
}

func cloneBalanceResult(in *ports.WalletBalanceResult) *ports.WalletBalanceResult {
	cp := *in
	cp.Assets = slices.Clone(in.Assets)
	return &cp
}

func clonePricesResult(in *ports.PricesResult) *ports.PricesResult {
	cp := *in
	cp.Prices = slices.Clone(in.Prices)
	return &cp
}

// GetBalance looks up cached balance. Returns (result, isStale, nil). If not found, returns (nil, false, nil).
func (c *MemoryCryptoCache) GetBalance(ctx context.Context, cacheKey string) (*ports.WalletBalanceResult, bool, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()

	now := time.Now()
	// Check fresh
	if entry, ok := c.freshBal[cacheKey]; ok {
		if now.Before(entry.expiresAt) {
			res := cloneBalanceResult(entry.value)
			res.IsStale = false
			return res, false, nil
		}
	}

	// Check stale
	if entry, ok := c.staleBal[cacheKey]; ok {
		if now.Before(entry.expiresAt) {
			res := cloneBalanceResult(entry.value)
			res.IsStale = true
			return res, true, nil
		}
	}

	return nil, false, nil
}

// SetBalance saves both fresh and stale copies of the balance.
func (c *MemoryCryptoCache) SetBalance(ctx context.Context, cacheKey string, result *ports.WalletBalanceResult, freshTTL, staleTTL time.Duration) error {
	c.mu.Lock()
	defer c.mu.Unlock()

	now := time.Now()
	if len(c.freshBal) >= maxBalanceCacheEntries {
		for k, e := range c.freshBal {
			if !now.Before(e.expiresAt) {
				delete(c.freshBal, k)
			}
		}
		if len(c.freshBal) >= maxBalanceCacheEntries {
			for k := range c.freshBal {
				delete(c.freshBal, k)
				break
			}
		}
	}
	if len(c.staleBal) >= maxBalanceCacheEntries {
		for k, e := range c.staleBal {
			if !now.Before(e.expiresAt) {
				delete(c.staleBal, k)
			}
		}
		if len(c.staleBal) >= maxBalanceCacheEntries {
			for k := range c.staleBal {
				delete(c.staleBal, k)
				break
			}
		}
	}

	c.freshBal[cacheKey] = cacheEntry[*ports.WalletBalanceResult]{
		value:     cloneBalanceResult(result),
		expiresAt: now.Add(freshTTL),
	}
	c.staleBal[cacheKey] = cacheEntry[*ports.WalletBalanceResult]{
		value:     cloneBalanceResult(result),
		expiresAt: now.Add(staleTTL),
	}
	return nil
}

// GetPrices looks up cached prices.
func (c *MemoryCryptoCache) GetPrices(ctx context.Context) (*ports.PricesResult, bool, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()

	now := time.Now()
	if c.freshPrices != nil && now.Before(c.freshPrices.expiresAt) {
		res := clonePricesResult(c.freshPrices.value)
		res.IsStale = false
		return res, false, nil
	}

	if c.stalePrices != nil && now.Before(c.stalePrices.expiresAt) {
		res := clonePricesResult(c.stalePrices.value)
		res.IsStale = true
		return res, true, nil
	}

	return nil, false, nil
}

// SetPrices saves fresh and stale prices.
func (c *MemoryCryptoCache) SetPrices(ctx context.Context, result *ports.PricesResult, freshTTL, staleTTL time.Duration) error {
	c.mu.Lock()
	defer c.mu.Unlock()

	now := time.Now()
	c.freshPrices = &cacheEntry[*ports.PricesResult]{
		value:     clonePricesResult(result),
		expiresAt: now.Add(freshTTL),
	}
	c.stalePrices = &cacheEntry[*ports.PricesResult]{
		value:     clonePricesResult(result),
		expiresAt: now.Add(staleTTL),
	}
	return nil
}

// DoBalance coalesces in-flight balance requests using singleflight.
func (c *MemoryCryptoCache) DoBalance(ctx context.Context, cacheKey string, fn func() (*ports.WalletBalanceResult, error)) (*ports.WalletBalanceResult, error) {
	val, err, _ := c.sfGroup.Do(cacheKey, func() (any, error) {
		return fn()
	})
	if err != nil {
		return nil, err
	}
	return val.(*ports.WalletBalanceResult), nil
}

// DoPrices coalesces in-flight prices requests using singleflight.
func (c *MemoryCryptoCache) DoPrices(ctx context.Context, fn func() (*ports.PricesResult, error)) (*ports.PricesResult, error) {
	val, err, _ := c.sfGroup.Do("prices_fetch", func() (any, error) {
		return fn()
	})
	if err != nil {
		return nil, err
	}
	return val.(*ports.PricesResult), nil
}

// SingleflightDo coalesces duplicate in-flight requests.
func (c *MemoryCryptoCache) SingleflightDo(key string, fn func() (any, error)) (any, error, bool) {
	return c.sfGroup.Do(key, fn)
}
