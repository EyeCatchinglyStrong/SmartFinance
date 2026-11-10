package crypto

import (
	"context"
	"errors"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
)

var (
	// ErrAllProvidersUnavailable is returned when every requested wallet balance lookup is unavailable.
	ErrAllProvidersUnavailable = errors.New("all crypto providers are unavailable")
)

// BalancesUseCase coordinates wallet balance lookups with validation, caching, singleflight coalescing, and stale fallback.
type BalancesUseCase struct {
	evmProvider     ports.BalanceProvider
	btcProvider     ports.BalanceProvider
	tronProvider    ports.BalanceProvider
	cache           ports.CryptoCache
	limiter         *infraCrypto.ProviderRateLimiter
	freshTTL        time.Duration
	staleTTL        time.Duration
}

// NewBalancesUseCase creates a new BalancesUseCase.
func NewBalancesUseCase(
	evm ports.BalanceProvider,
	btc ports.BalanceProvider,
	tron ports.BalanceProvider,
	cache ports.CryptoCache,
	limiter *infraCrypto.ProviderRateLimiter,
) *BalancesUseCase {
	if limiter == nil {
		limiter = infraCrypto.NewProviderRateLimiter()
	}
	return &BalancesUseCase{
		evmProvider:  evm,
		btcProvider:  btc,
		tronProvider: tron,
		cache:        cache,
		limiter:      limiter,
		freshTTL:     5 * time.Minute,
		staleTTL:     24 * time.Hour,
	}
}

// Execute looks up balances for up to 20 wallets.
func (uc *BalancesUseCase) Execute(ctx context.Context, wallets []ports.WalletRef) ([]ports.WalletBalanceResult, bool, error) {
	if len(wallets) == 0 {
		return []ports.WalletBalanceResult{}, false, nil
	}
	if len(wallets) > 20 {
		wallets = wallets[:20]
	}

	results := make([]ports.WalletBalanceResult, len(wallets))
	hasStale := false
	allUnavailable := true

	for i, w := range wallets {
		results[i].Index = i

		// 1. Validate public address per network
		valRes, err := address.Validate(w.Network, w.Address)
		if err != nil || !valRes.Valid || valRes.RefusedSecret {
			results[i].Status = "invalid_address"
			results[i].IsStale = false
			results[i].Assets = []ports.AssetBalance{}
			allUnavailable = false // invalid_address is a definitive answer, not unavailable
			continue
		}

		// 2. Compute privacy hash key
		cacheKey := infraCrypto.HashWalletKey(w.Network, w.Address)

		// 3. Check cache
		cached, isStale, _ := uc.cache.GetBalance(ctx, cacheKey)
		if cached != nil && !isStale {
			results[i] = *cached
			results[i].Index = i
			results[i].IsStale = false
			allUnavailable = false
			continue
		}

		// 4. Fetch from provider with rate limiting
		providerName := uc.getProviderName(w.Chain)
		_ = uc.limiter.Wait(ctx, providerName)

		assets, err := uc.fetchFromProvider(ctx, w.Chain, w.Network, w.Address)
		if err == nil {
			now := time.Now().UTC()
			res := ports.WalletBalanceResult{
				Index:     i,
				Status:    "ok",
				IsStale:   false,
				FetchedAt: &now,
				Assets:    assets,
			}
			_ = uc.cache.SetBalance(ctx, cacheKey, &res, uc.freshTTL, uc.staleTTL)
			results[i] = res
			allUnavailable = false
			continue
		}

		// 5. Provider failed: check if stale cache exists
		if cached != nil {
			results[i] = *cached
			results[i].Index = i
			results[i].IsStale = true
			hasStale = true
			allUnavailable = false
			continue
		}

		// 6. Complete failure without cache
		results[i].Status = "unavailable"
		results[i].IsStale = false
		results[i].Assets = []ports.AssetBalance{}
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
