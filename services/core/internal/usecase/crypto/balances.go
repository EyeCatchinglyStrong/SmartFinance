package crypto

import (
	"context"
	"errors"
	"sync"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

var (
	// ErrAllProvidersUnavailable is returned when every requested wallet balance lookup is unavailable.
	ErrAllProvidersUnavailable = errors.New("all crypto providers are unavailable")
)

// BalancesUseCase coordinates wallet balance lookups with validation, caching, rate limiting, and fallback.
type BalancesUseCase struct {
	evmProvider  ports.BalanceProvider
	btcProvider  ports.BalanceProvider
	tronProvider ports.BalanceProvider
	validator    ports.AddressValidator
	cache        ports.CryptoCache
	limiter      ports.RateLimiter
	freshTTL     time.Duration
	staleTTL     time.Duration
}

// NewBalancesUseCase creates a new BalancesUseCase.
func NewBalancesUseCase(
	evmProvider, btcProvider, tronProvider ports.BalanceProvider,
	validator ports.AddressValidator,
	cache ports.CryptoCache,
	limiter ports.RateLimiter,
) *BalancesUseCase {
	return &BalancesUseCase{
		evmProvider:  evmProvider,
		btcProvider:  btcProvider,
		tronProvider: tronProvider,
		validator:    validator,
		cache:        cache,
		limiter:      limiter,
		freshTTL:     5 * time.Minute,
		staleTTL:     24 * time.Hour,
	}
}

// Execute fetches balances for a slice of wallets (max 20) using bounded parallelism.
func (uc *BalancesUseCase) Execute(ctx context.Context, wallets []ports.WalletRef) ([]ports.WalletBalanceResult, bool, error) {
	if len(wallets) > 20 {
		wallets = wallets[:20]
	}

	results := make([]ports.WalletBalanceResult, len(wallets))
	const maxConcurrentWallets = 5
	sem := make(chan struct{}, maxConcurrentWallets)
	var wg sync.WaitGroup

	for i, w := range wallets {
		wg.Add(1)
		go func(idx int, w ports.WalletRef) {
			defer wg.Done()
			sem <- struct{}{}
			defer func() { <-sem }()

			results[idx].Index = idx
			addr := w.Address

			// 1. Validate public address per network
			if uc.validator != nil {
				var valid, refusedSecret bool
				var err error
				if norm, ok := uc.validator.(interface {
					ValidateAndNormalize(network, address string) (string, bool, bool, error)
				}); ok {
					var normalized string
					normalized, valid, refusedSecret, err = norm.ValidateAndNormalize(w.Network, w.Address)
					if normalized != "" {
						addr = normalized
					}
				} else {
					valid, refusedSecret, err = uc.validator.Validate(w.Network, w.Address)
				}
				if err != nil || !valid || refusedSecret {
					results[idx].Status = "invalid_address"
					results[idx].IsStale = false
					results[idx].Assets = []ports.AssetBalance{}
					return
				}
			}

			// 2. Compute privacy hash key
			cacheKey := ports.HashWalletKey(w.Network, addr)

			// 3. Check cache
			cached, isStale, _ := uc.cache.GetBalance(ctx, cacheKey)
			if cached != nil && !isStale {
				res := *cached
				res.Index = idx
				res.IsStale = false
				results[idx] = res
				return
			}

			// 4. Fetch from provider with rate limiting and singleflight coalescing
			freshRes, err := uc.cache.DoBalance(ctx, cacheKey, func() (*ports.WalletBalanceResult, error) {
				// Check fresh cache once more inside singleflight
				cVal, isStale, _ := uc.cache.GetBalance(ctx, cacheKey)
				if cVal != nil && !isStale {
					return cVal, nil
				}

				if uc.limiter != nil {
					providerName := uc.getProviderName(w.Chain)
					if werr := uc.limiter.Wait(ctx, providerName); werr != nil {
						return nil, werr
					}
				}

				assets, fetchErr := uc.fetchFromProvider(ctx, w.Chain, w.Network, addr)
				if fetchErr != nil {
					return nil, fetchErr
				}

				now := time.Now().UTC()
				res := &ports.WalletBalanceResult{
					Status:    "ok",
					IsStale:   false,
					FetchedAt: &now,
					Assets:    assets,
				}
				_ = uc.cache.SetBalance(ctx, cacheKey, res, uc.freshTTL, uc.staleTTL)
				return res, nil
			})

			if err == nil && freshRes != nil {
				res := *freshRes
				res.Index = idx
				results[idx] = res
				return
			}

			// 5. Provider failed: check if stale cache exists
			if cached != nil {
				res := *cached
				res.Index = idx
				res.IsStale = true
				results[idx] = res
				return
			}

			// 6. Complete failure without cache
			results[idx].Status = "unavailable"
			results[idx].IsStale = false
			results[idx].Assets = []ports.AssetBalance{}
		}(i, w)
	}
	wg.Wait()

	hasStale := false
	allUnavailable := true
	for _, r := range results {
		if r.Status != "unavailable" {
			allUnavailable = false
		}
		if r.IsStale {
			hasStale = true
		}
	}

	if allUnavailable && len(wallets) > 0 {
		return nil, false, ErrAllProvidersUnavailable
	}

	return results, hasStale, nil
}

func (uc *BalancesUseCase) getProviderName(chain string) string {
	switch chain {
	case "evm":
		return "etherscan"
	case "bitcoin":
		return "mempool"
	case "tron":
		return "trongrid"
	default:
		return "unknown"
	}
}

func (uc *BalancesUseCase) fetchFromProvider(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	switch chain {
	case "evm":
		if uc.evmProvider == nil {
			return nil, errors.New("evm provider not configured")
		}
		return uc.evmProvider.GetBalances(ctx, chain, network, address)
	case "bitcoin":
		if uc.btcProvider == nil {
			return nil, errors.New("bitcoin provider not configured")
		}
		return uc.btcProvider.GetBalances(ctx, chain, network, address)
	case "tron":
		if uc.tronProvider == nil {
			return nil, errors.New("tron provider not configured")
		}
		return uc.tronProvider.GetBalances(ctx, chain, network, address)
	default:
		return nil, errors.New("unsupported chain: " + chain)
	}
}
