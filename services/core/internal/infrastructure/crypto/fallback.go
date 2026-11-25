package crypto

import (
	"context"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// FallbackBalanceProvider wraps a primary BalanceProvider and falls back to a
// secondary provider (e.g., FakeCryptoProvider when DEMO_CRYPTO_FALLBACK=true)
// if the primary fails or is rate-limited.
type FallbackBalanceProvider struct {
	primary  ports.BalanceProvider
	fallback ports.BalanceProvider
}

func NewFallbackBalanceProvider(primary, fallback ports.BalanceProvider) *FallbackBalanceProvider {
	return &FallbackBalanceProvider{primary: primary, fallback: fallback}
}

func (p *FallbackBalanceProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if p.primary != nil {
		res, err := p.primary.GetBalances(ctx, chain, network, address)
		if err == nil {
			return res, nil
		}
	}
	return p.fallback.GetBalances(ctx, chain, network, address)
}

// FallbackPriceProvider wraps a primary PriceProvider with a fallback provider.
type FallbackPriceProvider struct {
	primary  ports.PriceProvider
	fallback ports.PriceProvider
}

func NewFallbackPriceProvider(primary, fallback ports.PriceProvider) *FallbackPriceProvider {
	return &FallbackPriceProvider{primary: primary, fallback: fallback}
}

func (p *FallbackPriceProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	if p.primary != nil {
		res, err := p.primary.GetPrices(ctx, symbols)
		if err == nil {
			return res, nil
		}
	}
	return p.fallback.GetPrices(ctx, symbols)
}

// FallbackIRRRateProvider wraps a primary IRRRateProvider with a fallback provider.
type FallbackIRRRateProvider struct {
	primary  ports.IRRRateProvider
	fallback ports.IRRRateProvider
}

func NewFallbackIRRRateProvider(primary, fallback ports.IRRRateProvider) *FallbackIRRRateProvider {
	return &FallbackIRRRateProvider{primary: primary, fallback: fallback}
}

func (p *FallbackIRRRateProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	if p.primary != nil {
		rate, err := p.primary.GetUSDTIRRRate(ctx)
		if err == nil {
			return rate, nil
		}
	}
	return p.fallback.GetUSDTIRRRate(ctx)
}
