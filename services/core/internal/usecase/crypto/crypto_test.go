package crypto_test

import (
	"context"
	"errors"
	"strings"
	"sync"
	"testing"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	cryptoUC "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
)

type testCache struct {
	mu          sync.RWMutex
	freshBal    map[string]*ports.WalletBalanceResult
	staleBal    map[string]*ports.WalletBalanceResult
	freshPrices *ports.PricesResult
	stalePrices *ports.PricesResult
}

func newTestCache() *testCache {
	return &testCache{
		freshBal: make(map[string]*ports.WalletBalanceResult),
		staleBal: make(map[string]*ports.WalletBalanceResult),
	}
}

func (c *testCache) GetBalance(ctx context.Context, key string) (*ports.WalletBalanceResult, bool, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if res, ok := c.freshBal[key]; ok {
		return res, false, nil
	}
	if res, ok := c.staleBal[key]; ok {
		return res, true, nil
	}
	return nil, false, nil
}

func (c *testCache) SetBalance(ctx context.Context, key string, result *ports.WalletBalanceResult, freshTTL, staleTTL time.Duration) error {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.freshBal[key] = result
	c.staleBal[key] = result
	return nil
}

func (c *testCache) GetPrices(ctx context.Context) (*ports.PricesResult, bool, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if c.freshPrices != nil {
		return c.freshPrices, false, nil
	}
	if c.stalePrices != nil {
		return c.stalePrices, true, nil
	}
	return nil, false, nil
}

func (c *testCache) SetPrices(ctx context.Context, result *ports.PricesResult, freshTTL, staleTTL time.Duration) error {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.freshPrices = result
	c.stalePrices = result
	return nil
}

func (c *testCache) DoBalance(ctx context.Context, key string, fn func() (*ports.WalletBalanceResult, error)) (*ports.WalletBalanceResult, error) {
	return fn()
}

func (c *testCache) DoPrices(ctx context.Context, fn func() (*ports.PricesResult, error)) (*ports.PricesResult, error) {
	return fn()
}

type testValidator struct{}

func (v *testValidator) Validate(network, address string) (bool, bool, error) {
	if strings.Contains(address, "Invalid") {
		return false, false, nil
	}
	return true, false, nil
}

type testBalanceProvider struct {
	balances []ports.AssetBalance
	err      error
}

func (p *testBalanceProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if p.err != nil {
		return nil, p.err
	}
	return p.balances, nil
}

type testPriceProvider struct {
	prices []ports.CryptoPrice
	err    error
}

func (p *testPriceProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	if p.err != nil {
		return nil, p.err
	}
	return p.prices, nil
}

type testRateProvider struct {
	rate string
	err  error
}

func (p *testRateProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	if p.err != nil {
		return "", p.err
	}
	return p.rate, nil
}

func TestBalancesUseCase_Scenarios(t *testing.T) {
	ctx := context.Background()
	validator := &testValidator{}
	provider := &testBalanceProvider{
		balances: []ports.AssetBalance{
			{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "1000000000000000000", Decimals: 18},
		},
	}
	cache := newTestCache()
	uc := cryptoUC.NewBalancesUseCase(provider, provider, provider, validator, cache, nil)

	t.Run("Valid and Invalid address mixed", func(t *testing.T) {
		wallets := []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
			{Chain: "evm", Network: "ethereum", Address: "0xInvalidAddressChecksum123"},
			{Chain: "bitcoin", Network: "bitcoin", Address: "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"},
		}

		results, hasStale, err := uc.Execute(ctx, wallets)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if hasStale {
			t.Fatalf("expected hasStale=false")
		}
		if len(results) != 3 {
			t.Fatalf("expected 3 results, got %d", len(results))
		}

		// Item 0: valid EVM
		if results[0].Index != 0 || results[0].Status != "ok" || len(results[0].Assets) == 0 {
			t.Errorf("unexpected item 0: %+v", results[0])
		}

		// Item 1: invalid address
		if results[1].Index != 1 || results[1].Status != "invalid_address" || len(results[1].Assets) != 0 {
			t.Errorf("unexpected item 1: %+v", results[1])
		}

		// Item 2: valid BTC
		if results[2].Index != 2 || results[2].Status != "ok" || len(results[2].Assets) == 0 {
			t.Errorf("unexpected item 2: %+v", results[2])
		}
	})

	t.Run("Stale fallback on provider error", func(t *testing.T) {
		failingProv := &testBalanceProvider{err: errors.New("upstream timeout")}
		staleCache := newTestCache()
		key := ports.HashWalletKey("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
		now := time.Now().UTC()
		staleCache.staleBal[key] = &ports.WalletBalanceResult{
			Index:     0,
			Status:    "ok",
			IsStale:   true,
			FetchedAt: &now,
			Assets: []ports.AssetBalance{
				{Symbol: "ETH", BalanceRaw: "2000000000000000000", Decimals: 18},
			},
		}

		fallbackUC := cryptoUC.NewBalancesUseCase(failingProv, failingProv, failingProv, validator, staleCache, nil)
		results, hasStale, err := fallbackUC.Execute(ctx, []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if !hasStale {
			t.Fatalf("expected hasStale=true")
		}
		if len(results) != 1 || !results[0].IsStale || results[0].Status != "ok" {
			t.Errorf("expected stale fallback result, got: %+v", results)
		}
	})

	t.Run("All unavailable without cache returns error", func(t *testing.T) {
		failingProv := &testBalanceProvider{err: errors.New("node down")}
		emptyCache := newTestCache()
		failUC := cryptoUC.NewBalancesUseCase(failingProv, failingProv, failingProv, validator, emptyCache, nil)

		_, _, err := failUC.Execute(ctx, []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
		})
		if !errors.Is(err, cryptoUC.ErrAllProvidersUnavailable) {
			t.Fatalf("expected ErrAllProvidersUnavailable, got: %v", err)
		}
	})
}

func TestPricesUseCase_Scenarios(t *testing.T) {
	ctx := context.Background()
	priceProv := &testPriceProvider{
		prices: []ports.CryptoPrice{
			{Symbol: "BTC", USDCents: "6800000", Change24hBP: 240},
			{Symbol: "ETH", USDCents: "350000", Change24hBP: 120},
			{Symbol: "USDT", USDCents: "100", Change24hBP: 0},
		},
	}
	rateProv := &testRateProvider{rate: "672500"}
	cache := newTestCache()

	uc := cryptoUC.NewPricesUseCase(priceProv, rateProv, cache, nil)

	t.Run("Prices success and integer IRR calculation", func(t *testing.T) {
		res, isStale, err := uc.Execute(ctx, []string{"BTC", "USDT"})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if isStale {
			t.Fatalf("expected isStale=false")
		}
		if res.USDTIRRMinor != "672500" {
			t.Errorf("unexpected USDTIRRMinor: %s", res.USDTIRRMinor)
		}
		if len(res.Prices) != 2 {
			t.Fatalf("expected 2 prices, got %d", len(res.Prices))
		}

		// Check BTC: 6800000 * 672500 / 100 = 45730000000
		var btcPrice *ports.CryptoPrice
		for i := range res.Prices {
			if res.Prices[i].Symbol == "BTC" {
				btcPrice = &res.Prices[i]
			}
		}
		if btcPrice == nil || btcPrice.IRRMinor != "45730000000" {
			t.Errorf("expected BTC IRR minor 45730000000, got: %+v", btcPrice)
		}
	})

	t.Run("Stale fallback on price provider failure", func(t *testing.T) {
		failingPrice := &testPriceProvider{err: errors.New("rate limited")}
		staleCache := newTestCache()
		staleCache.stalePrices = &ports.PricesResult{
			USDTIRRMinor: "670000",
			IsStale:      true,
			PricedAt:     time.Now().UTC().Add(-10 * time.Minute),
			Prices: []ports.CryptoPrice{
				{Symbol: "BTC", USDCents: "6500000", IRRMinor: "43550000000", Change24hBP: 100},
			},
		}

		fallbackUC := cryptoUC.NewPricesUseCase(failingPrice, rateProv, staleCache, nil)
		res, isStale, err := fallbackUC.Execute(ctx, []string{"BTC"})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if !isStale {
			t.Fatalf("expected isStale=true")
		}
		if len(res.Prices) != 1 || res.Prices[0].Symbol != "BTC" {
			t.Errorf("unexpected fallback prices: %+v", res)
		}
	})

	t.Run("Prices cache hit returns cached prices without provider call", func(t *testing.T) {
		hitCache := newTestCache()
		hitCache.freshPrices = &ports.PricesResult{
			USDTIRRMinor: "672500",
			IsStale:      false,
			PricedAt:     time.Now().UTC(),
			Prices: []ports.CryptoPrice{
				{Symbol: "BTC", USDCents: "6800000", IRRMinor: "45730000000", Change24hBP: 240},
				{Symbol: "ETH", USDCents: "350000", IRRMinor: "2353750000", Change24hBP: 120},
				{Symbol: "USDT", USDCents: "100", IRRMinor: "672500", Change24hBP: 0},
			},
		}

		failPrice := &testPriceProvider{err: errors.New("should not be called")}
		cacheUC := cryptoUC.NewPricesUseCase(failPrice, rateProv, hitCache, nil)
		res, isStale, err := cacheUC.Execute(ctx, []string{"BTC", "ETH"})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if isStale {
			t.Fatalf("expected isStale=false")
		}
		if len(res.Prices) != 2 {
			t.Fatalf("expected 2 prices, got %d", len(res.Prices))
		}
	})

	t.Run("Multi-chain balance fetch with rate limiter", func(t *testing.T) {
		val := &testValidator{}
		prov := &testBalanceProvider{
			balances: []ports.AssetBalance{{Symbol: "TEST", BalanceRaw: "100", Decimals: 6}},
		}
		var (
			waitedMu        sync.Mutex
			waitedProviders []string
		)
		mockLimiter := &testMockLimiter{
			waitFn: func(ctx context.Context, provider string) error {
				waitedMu.Lock()
				waitedProviders = append(waitedProviders, provider)
				waitedMu.Unlock()
				return nil
			},
		}
		multiUC := cryptoUC.NewBalancesUseCase(prov, prov, prov, val, newTestCache(), mockLimiter)
		res, _, err := multiUC.Execute(ctx, []ports.WalletRef{
			{Chain: "evm", Network: "ethereum", Address: "0x52908400098527886E0F7030069857D2E4169EE7"},
			{Chain: "bitcoin", Network: "bitcoin", Address: "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"},
			{Chain: "tron", Network: "tron", Address: "TMuA6YqfCeX8EhbfYEg5y7S4DqzKixLuyX"},
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if len(res) != 3 {
			t.Fatalf("expected 3 results, got %d", len(res))
		}
		waitedMu.Lock()
		gotWaits := len(waitedProviders)
		waitedMu.Unlock()
		if gotWaits != 3 {
			t.Errorf("expected 3 rate limiter waits, got %d", gotWaits)
		}
	})
}

type testMockLimiter struct {
	waitFn func(ctx context.Context, provider string) error
}

func (l *testMockLimiter) Wait(ctx context.Context, provider string) error {
	if l.waitFn != nil {
		return l.waitFn(ctx, provider)
	}
	return nil
}
