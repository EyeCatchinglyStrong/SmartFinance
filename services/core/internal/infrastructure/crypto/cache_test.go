package crypto

import (
	"context"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

func TestMemoryCryptoCache_FreshAndStale(t *testing.T) {
	cache := NewMemoryCryptoCache()
	ctx := context.Background()
	key := HashWalletKey("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")

	// 1. Miss initially
	res, isStale, err := cache.GetBalance(ctx, key)
	require.NoError(t, err)
	require.Nil(t, res)
	require.False(t, isStale)

	// 2. Set with 50ms fresh and 200ms stale
	now := time.Now()
	val := &ports.WalletBalanceResult{
		Index:     0,
		Status:    "ok",
		IsStale:   false,
		FetchedAt: &now,
		Assets: []ports.AssetBalance{
			{Symbol: "ETH", BalanceRaw: "1000000000000000000", Decimals: 18},
		},
	}
	err = cache.SetBalance(ctx, key, val, 50*time.Millisecond, 200*time.Millisecond)
	require.NoError(t, err)

	// 3. Fresh hit immediately
	res, isStale, err = cache.GetBalance(ctx, key)
	require.NoError(t, err)
	require.NotNil(t, res)
	require.False(t, isStale)
	require.Equal(t, "1000000000000000000", res.Assets[0].BalanceRaw)

	// 4. Wait 60ms: fresh expired, stale hit
	time.Sleep(60 * time.Millisecond)
	res, isStale, err = cache.GetBalance(ctx, key)
	require.NoError(t, err)
	require.NotNil(t, res)
	require.True(t, isStale)

	// 5. Wait another 150ms: stale expired -> complete miss
	time.Sleep(150 * time.Millisecond)
	res, isStale, err = cache.GetBalance(ctx, key)
	require.NoError(t, err)
	require.Nil(t, res)
}

func TestMemoryCryptoCache_Singleflight(t *testing.T) {
	cache := NewMemoryCryptoCache()
	var callCount int32
	key := "shared-key"

	var wg sync.WaitGroup
	for i := 0; i < 20; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			val, err, _ := cache.SingleflightDo(key, func() (any, error) {
				atomic.AddInt32(&callCount, 1)
				time.Sleep(20 * time.Millisecond)
				return "coalesced-result", nil
			})
			require.NoError(t, err)
			require.Equal(t, "coalesced-result", val)
		}()
	}
	wg.Wait()

	require.Equal(t, int32(1), atomic.LoadInt32(&callCount))

	// Test DoBalance
	balRes, err := cache.DoBalance(context.Background(), "bal-key", func() (*ports.WalletBalanceResult, error) {
		return &ports.WalletBalanceResult{Index: 0, Status: "ok"}, nil
	})
	require.NoError(t, err)
	require.Equal(t, "ok", balRes.Status)

	// Test DoPrices
	priceRes, err := cache.DoPrices(context.Background(), func() (*ports.PricesResult, error) {
		return &ports.PricesResult{USDTIRRMinor: "670000"}, nil
	})
	require.NoError(t, err)
	require.Equal(t, "670000", priceRes.USDTIRRMinor)

	// Test GetPrices and SetPrices fresh and stale
	now := time.Now()
	pResult := &ports.PricesResult{USDTIRRMinor: "675000", PricedAt: now}
	err = cache.SetPrices(context.Background(), pResult, 100*time.Millisecond, 500*time.Millisecond)
	require.NoError(t, err)

	pGot, isStale, err := cache.GetPrices(context.Background())
	require.NoError(t, err)
	require.False(t, isStale)
	require.Equal(t, "675000", pGot.USDTIRRMinor)

	time.Sleep(120 * time.Millisecond)
	pGotStale, isStale2, err := cache.GetPrices(context.Background())
	require.NoError(t, err)
	require.True(t, isStale2)
	require.Equal(t, "675000", pGotStale.USDTIRRMinor)
}

func TestProviderRateLimiter(t *testing.T) {
	lim := NewProviderRateLimiter()
	ctx := context.Background()

	// Mempool allows 5 burst immediately
	for i := 0; i < 5; i++ {
		err := lim.Wait(ctx, "mempool")
		require.NoError(t, err)
	}

	// Unknown provider returns nil
	err := lim.Wait(ctx, "unknown_provider")
	require.NoError(t, err)

	// SetLimiter override
	lim.SetLimiter("custom", 10, 10)
	err = lim.Wait(ctx, "custom")
	require.NoError(t, err)
}
