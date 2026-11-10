package crypto

import (
	"context"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	"github.com/stretchr/testify/require"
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
}

func TestProviderRateLimiter(t *testing.T) {
	lim := NewProviderRateLimiter()
	ctx := context.Background()

	// Mempool allows 5 burst immediately
	for i := 0; i < 5; i++ {
		err := lim.Wait(ctx, "mempool")
		require.NoError(t, err)
	}
}
