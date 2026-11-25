package crypto

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"time"
)

// HashWalletKey computes sha256(network:address) hex string per INV-8 & research R2.
func HashWalletKey(network, address string) string {
	sum := sha256.Sum256([]byte(fmt.Sprintf("%s:%s", network, address)))
	return hex.EncodeToString(sum[:])
}

// WalletRef represents a public wallet reference for balance lookup.
type WalletRef struct {
	Chain   string
	Network string
	Address string
}

// AssetBalance represents the balance of a single native coin or token.
type AssetBalance struct {
	Symbol          string  `json:"symbol"`
	ContractAddress *string `json:"contract_address"`
	BalanceRaw      string  `json:"balance_raw"`
	Decimals        int     `json:"decimals"`
}

// WalletBalanceResult represents the resolved balances for a single wallet.
type WalletBalanceResult struct {
	Index     int            `json:"index"`
	Status    string         `json:"status"` // ok, invalid_address, unavailable
	IsStale   bool           `json:"is_stale"`
	FetchedAt *time.Time     `json:"fetched_at"`
	Assets    []AssetBalance `json:"assets"`
}

// CryptoPrice represents unit prices in USD cents and IRR minor units.
type CryptoPrice struct {
	Symbol      string `json:"symbol"`
	USDCents    string `json:"usd_cents"`
	IRRMinor    string `json:"irr_minor"`
	Change24hBP int    `json:"change_24h_bp"`
}

// PricesResult represents the price response.
type PricesResult struct {
	USDTIRRMinor string        `json:"usdt_irr_minor"`
	IsStale      bool          `json:"is_stale"`
	PricedAt     time.Time     `json:"priced_at"`
	Prices       []CryptoPrice `json:"prices"`
}

// AddressValidator abstracts validating blockchain addresses and refusing secrets.
type AddressValidator interface {
	Validate(network, address string) (valid bool, refusedSecret bool, err error)
}

// RateLimiter abstracts rate limiting provider calls.
type RateLimiter interface {
	Wait(ctx context.Context, provider string) error
}

// BalanceProvider abstracts fetching balances for a specific chain and network.
type BalanceProvider interface {
	GetBalances(ctx context.Context, chain, network, address string) ([]AssetBalance, error)
}

// PriceProvider abstracts fetching USD prices and 24h change basis points.
type PriceProvider interface {
	GetPrices(ctx context.Context, symbols []string) ([]CryptoPrice, error)
}

// IRRRateProvider abstracts fetching the USDT/IRR rate in Rials.
type IRRRateProvider interface {
	GetUSDTIRRRate(ctx context.Context) (string, error)
}

// CryptoCache abstracts caching for wallet balances and prices.
type CryptoCache interface {
	GetBalance(ctx context.Context, cacheKey string) (*WalletBalanceResult, bool, error)
	SetBalance(ctx context.Context, cacheKey string, result *WalletBalanceResult, freshTTL, staleTTL time.Duration) error
	GetPrices(ctx context.Context) (*PricesResult, bool, error)
	SetPrices(ctx context.Context, result *PricesResult, freshTTL, staleTTL time.Duration) error
	DoBalance(ctx context.Context, cacheKey string, fn func() (*WalletBalanceResult, error)) (*WalletBalanceResult, error)
	DoPrices(ctx context.Context, fn func() (*PricesResult, error)) (*PricesResult, error)
}
