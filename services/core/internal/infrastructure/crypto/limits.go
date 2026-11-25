package crypto

import (
	"context"
	"errors"
	"fmt"
	"sync"
	"time"

	"golang.org/x/time/rate"
)

// ErrRateLimitTimeout is returned when waiting for a rate limiter token exceeds the timeout.
var ErrRateLimitTimeout = errors.New("rate limit wait timeout")

// ProviderRateLimiter manages per-provider token buckets using golang.org/x/time/rate.
type ProviderRateLimiter struct {
	mu       sync.RWMutex
	limiters map[string]*rate.Limiter
	timeout  time.Duration
}

// NewProviderRateLimiter creates limiters with research R2 defaults.
func NewProviderRateLimiter() *ProviderRateLimiter {
	l := &ProviderRateLimiter{
		limiters: make(map[string]*rate.Limiter),
		timeout:  3 * time.Second,
	}

	// Defaults from research R2:
	// Etherscan 4 rps, TronGrid 10 rps, mempool 5 rps, CoinGecko 0.5 rps, Nobitex 2 rps.
	l.limiters["etherscan"] = rate.NewLimiter(rate.Limit(4), 4)
	l.limiters["trongrid"] = rate.NewLimiter(rate.Limit(10), 10)
	l.limiters["mempool"] = rate.NewLimiter(rate.Limit(5), 5)
	l.limiters["coingecko"] = rate.NewLimiter(rate.Every(2*time.Second), 1) // 0.5 rps
	l.limiters["nobitex"] = rate.NewLimiter(rate.Limit(2), 2)

	return l
}

// SetLimiter allows overriding a provider's rate limit.
func (p *ProviderRateLimiter) SetLimiter(provider string, r rate.Limit, burst int) {
	p.mu.Lock()
	defer p.mu.Unlock()
	p.limiters[provider] = rate.NewLimiter(r, burst)
}

// Wait waits for permission to call the provider, or returns ErrRateLimitTimeout if timeout (3 s) is exceeded.
func (p *ProviderRateLimiter) Wait(ctx context.Context, provider string) error {
	p.mu.RLock()
	limiter, ok := p.limiters[provider]
	p.mu.RUnlock()

	if !ok {
		return nil // No limiter configured
	}

	ctxTimeout, cancel := context.WithTimeout(ctx, p.timeout)
	defer cancel()

	if err := limiter.Wait(ctxTimeout); err != nil {
		if errors.Is(err, context.DeadlineExceeded) || errors.Is(ctxTimeout.Err(), context.DeadlineExceeded) {
			return fmt.Errorf("%w for provider %s", ErrRateLimitTimeout, provider)
		}
		return err
	}
	return nil
}
