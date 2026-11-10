package crypto

import (
	"sync"
	"time"

	"golang.org/x/time/rate"
)

// DeviceRateLimiter enforces per-device rate limits:
// 30 requests/hour for balances, 60 requests/hour for prices (FR-013).
type DeviceRateLimiter struct {
	mu           sync.Mutex
	balanceLimit map[string]*rate.Limiter
	priceLimit   map[string]*rate.Limiter
}

// NewDeviceRateLimiter creates a new DeviceRateLimiter.
func NewDeviceRateLimiter() *DeviceRateLimiter {
	return &DeviceRateLimiter{
		balanceLimit: make(map[string]*rate.Limiter),
		priceLimit:   make(map[string]*rate.Limiter),
	}
}

// AllowBalances checks if a device is permitted to request balances (30/h).
func (d *DeviceRateLimiter) AllowBalances(deviceID string) (bool, time.Duration) {
	d.mu.Lock()
	defer d.mu.Unlock()

	limiter, ok := d.balanceLimit[deviceID]
	if !ok {
		// 30 per hour = 1 token every 2 minutes, capacity 30
		limiter = rate.NewLimiter(rate.Every(2*time.Minute), 30)
		d.balanceLimit[deviceID] = limiter
	}

	if limiter.Allow() {
		return true, 0
	}
	return false, 2 * time.Minute
}

// AllowPrices checks if a device is permitted to request prices (60/h).
func (d *DeviceRateLimiter) AllowPrices(deviceID string) (bool, time.Duration) {
	d.mu.Lock()
	defer d.mu.Unlock()

	limiter, ok := d.priceLimit[deviceID]
	if !ok {
		// 60 per hour = 1 token every 1 minute, capacity 60
		limiter = rate.NewLimiter(rate.Every(1*time.Minute), 60)
		d.priceLimit[deviceID] = limiter
	}

	if limiter.Allow() {
		return true, 0
	}
	return false, 1 * time.Minute
}
