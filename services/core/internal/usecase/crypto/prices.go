package crypto

import (
	"context"
	"math/big"
	"strings"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

// PricesUseCase coordinates crypto price lookups with CoinGecko and Nobitex rates, caching, and stale fallback.
type PricesUseCase struct {
	priceProvider ports.PriceProvider
	rateProvider  ports.IRRRateProvider
	cache         ports.CryptoCache
	limiter       *infraCrypto.ProviderRateLimiter
	freshTTL      time.Duration
	staleTTL      time.Duration
}

// NewPricesUseCase creates a new PricesUseCase.
func NewPricesUseCase(
	priceProvider ports.PriceProvider,
	rateProvider ports.IRRRateProvider,
	cache ports.CryptoCache,
	limiter *infraCrypto.ProviderRateLimiter,
) *PricesUseCase {
	if limiter == nil {
		limiter = infraCrypto.NewProviderRateLimiter()
	}
	return &PricesUseCase{
		priceProvider: priceProvider,
		rateProvider:  rateProvider,
		cache:         cache,
		limiter:       limiter,
		freshTTL:      5 * time.Minute,
		staleTTL:      24 * time.Hour,
	}
}

// Execute looks up prices for requested symbols (e.g. BTC, ETH, USDT).
func (uc *PricesUseCase) Execute(ctx context.Context, symbols []string) (*ports.PricesResult, bool, error) {
	if len(symbols) == 0 {
		symbols = []string{"BTC", "ETH", "USDT"}
	}

	// 1. Check cache
	cached, isStale, _ := uc.cache.GetPrices(ctx)
	if cached != nil && !isStale && containsAllSymbols(cached.Prices, symbols) {
		filtered := filterPrices(cached, symbols)
		return filtered, false, nil
	}

	// 2. Fetch from providers
	_ = uc.limiter.Wait(ctx, "coingecko")
	prices, priceErr := uc.priceProvider.GetPrices(ctx, symbols)

	_ = uc.limiter.Wait(ctx, "nobitex")
	usdtIRR, irrErr := uc.rateProvider.GetUSDTIRRRate(ctx)

	// 3. If both succeeded, calculate IRR prices and update cache
	if priceErr == nil && irrErr == nil {
		now := time.Now().UTC()
		calculatedPrices := make([]ports.CryptoPrice, len(prices))
		for i, p := range prices {
			irrMinor := calculateIRRMinor(p.USDCents, usdtIRR)
			calculatedPrices[i] = ports.CryptoPrice{
				Symbol:      p.Symbol,
				USDCents:    p.USDCents,
				IRRMinor:    irrMinor,
				Change24hBP: p.Change24hBP,
			}
		}

		result := &ports.PricesResult{
			USDTIRRMinor: usdtIRR,
			IsStale:      false,
			PricedAt:     now,
			Prices:       calculatedPrices,
		}
		_ = uc.cache.SetPrices(ctx, result, uc.freshTTL, uc.staleTTL)
		return filterPrices(result, symbols), false, nil
	}

	// 4. If providers failed, check for stale cache fallback
	if cached != nil {
		filtered := filterPrices(cached, symbols)
		filtered.IsStale = true
		return filtered, true, nil
	}

	// 5. No cache available
	return nil, false, ErrAllProvidersUnavailable
}

// calculateIRRMinor computes: (usd_cents * usdt_irr_minor) / 100 using integer arithmetic (INV-7).
func calculateIRRMinor(usdCentsStr, usdtIRRStr string) string {
	usdCents, ok1 := new(big.Int).SetString(usdCentsStr, 10)
	usdtIRR, ok2 := new(big.Int).SetString(usdtIRRStr, 10)
	if !ok1 || !ok2 {
		return "0"
	}

	// prod = usd_cents * usdt_irr_minor
	prod := new(big.Int).Mul(usdCents, usdtIRR)
	// irr_minor = prod / 100
	irrMinor := new(big.Int).Quo(prod, big.NewInt(100))
	return irrMinor.String()
}

func containsAllSymbols(prices []ports.CryptoPrice, requested []string) bool {
	existing := make(map[string]bool)
	for _, p := range prices {
		existing[strings.ToUpper(p.Symbol)] = true
	}
	for _, req := range requested {
		if !existing[strings.ToUpper(strings.TrimSpace(req))] {
			return false
		}
	}
	return true
}

func filterPrices(res *ports.PricesResult, symbols []string) *ports.PricesResult {
	reqMap := make(map[string]bool)
	for _, s := range symbols {
		reqMap[strings.ToUpper(strings.TrimSpace(s))] = true
	}

	var filtered []ports.CryptoPrice
	for _, p := range res.Prices {
		if reqMap[strings.ToUpper(p.Symbol)] {
			filtered = append(filtered, p)
		}
	}

	return &ports.PricesResult{
		USDTIRRMinor: res.USDTIRRMinor,
		IsStale:      res.IsStale,
		PricedAt:     res.PricedAt,
		Prices:       filtered,
	}
}
