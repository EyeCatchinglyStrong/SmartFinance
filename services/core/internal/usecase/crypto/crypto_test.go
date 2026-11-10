package crypto

import (
	"context"
	"errors"
	"testing"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/stretchr/testify/require"
)

func TestBalancesUseCase_Scenarios(t *testing.T) {
	ctx := context.Background()
	fake := infraCrypto.NewFakeCryptoProvider()
	cache := infraCrypto.NewMemoryCryptoCache()
	uc := NewBalancesUseCase(fake, fake, fake, cache, nil)

	t.Run("Valid and Invalid address mixed", func(t *testing.T) {
		wallets := []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
			{Chain: "evm", Network: "ethereum", Address: "0xInvalidAddressChecksum123"},
			{Chain: "bitcoin", Network: "bitcoin", Address: "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"},
		}

		results, hasStale, err := uc.Execute(ctx, wallets)
		require.NoError(t, err)
		require.False(t, hasStale)
		require.Len(t, results, 3)

		// Item 0: valid EVM
		require.Equal(t, 0, results[0].Index)
		require.Equal(t, "ok", results[0].Status)
		require.NotEmpty(t, results[0].Assets)

		// Item 1: invalid address
		require.Equal(t, 1, results[1].Index)
		require.Equal(t, "invalid_address", results[1].Status)
		require.Empty(t, results[1].Assets)

		// Item 2: valid BTC
		require.Equal(t, 2, results[2].Index)
		require.Equal(t, "ok", results[2].Status)
		require.NotEmpty(t, results[2].Assets)
	})

	t.Run("Stale fallback on provider error", func(t *testing.T) {
		freshCache := infraCrypto.NewMemoryCryptoCache()
		addr := "0x52908400098527886E0F7030069857D2E4169EE7"
		key := infraCrypto.HashWalletKey("ethereum", addr)

		// Prime cache with a short fresh TTL and long stale TTL
		staleVal := &ports.WalletBalanceResult{
			Index:   0,
			Status:  "ok",
			IsStale: true,
			Assets: []ports.AssetBalance{
				{Symbol: "ETH", BalanceRaw: "2000000000000000000", Decimals: 18},
			},
		}
		_ = freshCache.SetBalance(ctx, key, staleVal, 10*time.Millisecond, 1*time.Hour)
		time.Sleep(20 * time.Millisecond) // Let fresh expire, now in stale window

		// Set provider to return error
		failingFake := infraCrypto.NewFakeCryptoProvider()
		failingFake.SetBalanceError(errors.New("provider timeout"))

		staleUC := NewBalancesUseCase(failingFake, failingFake, failingFake, freshCache, nil)
		results, hasStale, err := staleUC.Execute(ctx, []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: addr},
		})
		require.NoError(t, err)
		require.True(t, hasStale)
		require.Len(t, results, 1)
		require.Equal(t, "ok", results[0].Status)
		require.True(t, results[0].IsStale)
		require.Equal(t, "2000000000000000000", results[0].Assets[0].BalanceRaw)
	})

	t.Run("All unavailable without cache returns error", func(t *testing.T) {
		emptyCache := infraCrypto.NewMemoryCryptoCache()
		failingFake := infraCrypto.NewFakeCryptoProvider()
		failingFake.SetBalanceError(errors.New("503 upstream down"))

		ucFail := NewBalancesUseCase(failingFake, failingFake, failingFake, emptyCache, nil)
		results, hasStale, err := ucFail.Execute(ctx, []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
		})
		require.ErrorIs(t, err, ErrAllProvidersUnavailable)
		require.False(t, hasStale)
		require.Nil(t, results)
	})
}

func TestPricesUseCase_Scenarios(t *testing.T) {
	ctx := context.Background()
	fake := infraCrypto.NewFakeCryptoProvider()
	cache := infraCrypto.NewMemoryCryptoCache()
	uc := NewPricesUseCase(fake, fake, cache, nil)

	t.Run("Prices success and integer IRR calculation", func(t *testing.T) {
		res, isStale, err := uc.Execute(ctx, []string{"BTC", "USDT"})
		require.NoError(t, err)
		require.False(t, isStale)
		require.NotNil(t, res)
		require.Equal(t, "672500", res.USDTIRRMinor) // 67,250 Toman = 672,500 Rials

		require.Len(t, res.Prices, 2)
		for _, p := range res.Prices {
			if p.Symbol == "USDT" {
				require.Equal(t, "100", p.USDCents)       // $1.00 = 100 cents
				require.Equal(t, "672500", p.IRRMinor)    // (100 * 672500) / 100 = 672500
			}
			if p.Symbol == "BTC" {
				require.Equal(t, "6845000", p.USDCents)   // $68,450.00 = 6,845,000 cents
				require.Equal(t, "46032625000", p.IRRMinor) // (6845000 * 672500) / 100 = 46,032,625,000 Rials
			}
		}
	})

	t.Run("Stale fallback on price provider failure", func(t *testing.T) {
		freshCache := infraCrypto.NewMemoryCryptoCache()
		stalePrices := &ports.PricesResult{
			USDTIRRMinor: "650000",
			IsStale:      true,
			PricedAt:     time.Now().Add(-10 * time.Minute),
			Prices: []ports.CryptoPrice{
				{Symbol: "BTC", USDCents: "6500000", IRRMinor: "42250000000", Change24hBP: 100},
			},
		}
		_ = freshCache.SetPrices(ctx, stalePrices, 10*time.Millisecond, 1*time.Hour)
		time.Sleep(20 * time.Millisecond)

		failingFake := infraCrypto.NewFakeCryptoProvider()
		failingFake.SetPriceError(errors.New("coingecko 429"))

		staleUC := NewPricesUseCase(failingFake, failingFake, freshCache, nil)
		res, isStale, err := staleUC.Execute(ctx, []string{"BTC"})
		require.NoError(t, err)
		require.True(t, isStale)
		require.NotNil(t, res)
		require.Equal(t, "6500000", res.Prices[0].USDCents)
	})
}
