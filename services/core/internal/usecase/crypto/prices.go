package crypto

import (
	"context"
	"errors"
	"math/big"
	"strings"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// PricesUseCase coordinates crypto price lookups with CoinGecko and Nobitex rates, caching, and stale fallback.
type PricesUseCase struct {
	priceProvider ports.PriceProvider
	rateProvider  ports.IRRRateProvider
	cache         ports.CryptoCache
	limiter       ports.RateLimiter
	freshTTL      time.Duration
	staleTTL      time.Duration
}

// NewPricesUseCase creates a new PricesUseCase.
func NewPricesUseCase(
	priceProvider ports.PriceProvider,
	rateProvider ports.IRRRateProvider,
	cache ports.CryptoCache,
	limiter ports.RateLimiter,
) *PricesUseCase {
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

	// 2. Fetch from providers with singleflight coalescing
	result, err := uc.cache.DoPrices(ctx, func() (*ports.PricesResult, error) {
		// Double check fresh cache inside singleflight
		cVal, isStale, _ := uc.cache.GetPrices(ctx)
		if cVal != nil && !isStale && containsAllSymbols(cVal.Prices, symbols) {
			return cVal, nil
		}

		if uc.limiter != nil {
			if werr := uc.limiter.Wait(ctx, "coingecko"); werr != nil {
				return nil, werr
			}
		}
		prices, priceErr := uc.priceProvider.GetPrices(ctx, symbols)

		if uc.limiter != nil {
			if werr := uc.limiter.Wait(ctx, "nobitex"); werr != nil {
				return nil, werr
			}
		}
		usdtIRR, irrErr := uc.rateProvider.GetUSDTIRRRate(ctx)

		if priceErr != nil || irrErr != nil {
			return nil, errors.New("provider failure")
		}

		now := time.Now().UTC()
		calculatedPrices := make([]ports.CryptoPrice, len(prices))
		seen := make(map[string]bool, len(prices))
		for i, p := range prices {
			irrMinor := calculateIRRMinor(p.USDCents, usdtIRR)
			calculatedPrices[i] = ports.CryptoPrice{
				Symbol:      p.Symbol,
				USDCents:    p.USDCents,
				IRRMinor:    irrMinor,
				Change24hBP: p.Change24hBP,
			}
			seen[strings.ToUpper(p.Symbol)] = true
		}

		// Merge any fresh cached symbols not in this subset request to avoid thrashing.
		if cVal != nil && !isStale {
			for _, cp := range cVal.Prices {
				if !seen[strings.ToUpper(cp.Symbol)] {
					calculatedPrices = append(calculatedPrices, cp)
				}
			}
		}

		res := &ports.PricesResult{
			USDTIRRMinor: usdtIRR,
			IsStale:      false,
			PricedAt:     now,
			Prices:       calculatedPrices,
		}
		_ = uc.cache.SetPrices(ctx, res, uc.freshTTL, uc.staleTTL)
		return res, nil
	})

	if err == nil && result != nil {
		return filterPrices(result, symbols), false, nil
	}

	// 3. If providers failed, check for stale cache fallback
	if cached != nil {
		filtered := filterPrices(cached, symbols)
		filtered.IsStale = true
		return filtered, true, nil
	}

	// 4. No cache available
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
