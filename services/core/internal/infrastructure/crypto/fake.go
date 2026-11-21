package crypto

import (
	"context"
	"fmt"
	"sync"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// FakeCryptoProvider implements ports.BalanceProvider, ports.PriceProvider, and ports.IRRRateProvider.
type FakeCryptoProvider struct {
	mu           sync.RWMutex
	balances     map[string][]ports.AssetBalance
	prices       map[string]ports.CryptoPrice
	usdtIRR      string
	balanceErr   error
	priceErr     error
	irrErr       error
	callCount    int
	balanceCalls map[string]int
}

// NewFakeCryptoProvider creates an initialized fake provider with realistic default fixtures.
func NewFakeCryptoProvider() *FakeCryptoProvider {
	usdtContract := "0xdAC17F958D2ee523a2206206994597C13D831ec7"
	tronUSDTContract := "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t"
	return &FakeCryptoProvider{
		balances: map[string][]ports.AssetBalance{
			"default_evm": {
				{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "142000000000000000", Decimals: 18},
				{Symbol: "USDT", ContractAddress: &usdtContract, BalanceRaw: "371000000", Decimals: 6},
			},
			"default_btc": {
				{Symbol: "BTC", ContractAddress: nil, BalanceRaw: "1840000", Decimals: 8},
			},
			"default_tron": {
				{Symbol: "TRX", ContractAddress: nil, BalanceRaw: "500000000", Decimals: 6},
				{Symbol: "USDT", ContractAddress: &tronUSDTContract, BalanceRaw: "200000000", Decimals: 6},
			},
		},
		prices: map[string]ports.CryptoPrice{
			"BTC":  {Symbol: "BTC", USDCents: "6845000", IRRMinor: "46032625000", Change24hBP: 240},
			"ETH":  {Symbol: "ETH", USDCents: "345000", IRRMinor: "2320125000", Change24hBP: 150},
			"USDT": {Symbol: "USDT", USDCents: "100", IRRMinor: "672500", Change24hBP: 0},
			"USDC": {Symbol: "USDC", USDCents: "100", IRRMinor: "672500", Change24hBP: 0},
			"TRX":  {Symbol: "TRX", USDCents: "16", IRRMinor: "107600", Change24hBP: -50},
		},
		usdtIRR:      "672500", // 67,250 Toman = 672,500 Rials
		balanceCalls: make(map[string]int),
	}
}

func (f *FakeCryptoProvider) SetBalance(network, address string, assets []ports.AssetBalance) {
	f.mu.Lock()
	defer f.mu.Unlock()
	key := fmt.Sprintf("%s:%s", network, address)
	f.balances[key] = assets
}

func (f *FakeCryptoProvider) SetBalanceError(err error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.balanceErr = err
}

func (f *FakeCryptoProvider) SetPriceError(err error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.priceErr = err
}

func (f *FakeCryptoProvider) SetIRRError(err error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.irrErr = err
}

func (f *FakeCryptoProvider) GetBalanceCallCount(network, address string) int {
	f.mu.RLock()
	defer f.mu.RUnlock()
	return f.balanceCalls[fmt.Sprintf("%s:%s", network, address)]
}

func (f *FakeCryptoProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	f.mu.Lock()
	f.callCount++
	key := fmt.Sprintf("%s:%s", network, address)
	f.balanceCalls[key]++
	err := f.balanceErr
	f.mu.Unlock()

	if err != nil {
		return nil, err
	}

	f.mu.RLock()
	defer f.mu.RUnlock()

	if assets, ok := f.balances[key]; ok {
		return assets, nil
	}

	// Fallback by chain
	switch chain {
	case "evm":
		return f.balances["default_evm"], nil
	case "bitcoin":
		return f.balances["default_btc"], nil
	case "tron":
		return f.balances["default_tron"], nil
	default:
		return nil, fmt.Errorf("unknown chain in fake provider: %s", chain)
	}
}

func (f *FakeCryptoProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	f.mu.RLock()
	defer f.mu.RUnlock()

	if f.priceErr != nil {
		return nil, f.priceErr
	}

	var results []ports.CryptoPrice
	for _, sym := range symbols {
		if p, ok := f.prices[sym]; ok {
			results = append(results, p)
		}
	}
	return results, nil
}

func (f *FakeCryptoProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	f.mu.RLock()
	defer f.mu.RUnlock()

	if f.irrErr != nil {
		return "", f.irrErr
	}
	return f.usdtIRR, nil
}
