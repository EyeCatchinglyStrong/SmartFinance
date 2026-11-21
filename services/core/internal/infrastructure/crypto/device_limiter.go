package crypto

import (
	"sync"
	"time"

	"golang.org/x/time/rate"
)

const (
	maxDeviceLimiterEntries = 10000
	deviceLimiterIdleTTL    = 2 * time.Hour
)

type deviceLimiterEntry struct {
	limiter  *rate.Limiter
	lastSeen time.Time
}

// DeviceRateLimiter enforces per-device rate limits:
// 30 requests/hour for balances, 60 requests/hour for prices (FR-013).
type DeviceRateLimiter struct {
	mu           sync.Mutex
	balanceLimit map[string]*deviceLimiterEntry
	priceLimit   map[string]*deviceLimiterEntry
}

// NewDeviceRateLimiter creates a new DeviceRateLimiter.
func NewDeviceRateLimiter() *DeviceRateLimiter {
	return &DeviceRateLimiter{
		balanceLimit: make(map[string]*deviceLimiterEntry),
		priceLimit:   make(map[string]*deviceLimiterEntry),
	}
}

func evictLimiterEntries(m map[string]*deviceLimiterEntry, now time.Time) {
	if len(m) < maxDeviceLimiterEntries {
		return
	}
	for k, e := range m {
		if now.Sub(e.lastSeen) > deviceLimiterIdleTTL {
			delete(m, k)
		}
	}
	if len(m) >= maxDeviceLimiterEntries {
		for k := range m {
			delete(m, k)
			break
		}
	}
}

// AllowBalances checks if a device is permitted to request balances (30/h).
func (d *DeviceRateLimiter) AllowBalances(deviceID string) (bool, time.Duration) {
	d.mu.Lock()
	defer d.mu.Unlock()

	now := time.Now()
	entry, ok := d.balanceLimit[deviceID]
	if !ok {
		evictLimiterEntries(d.balanceLimit, now)
		// 30 per hour = 1 token every 2 minutes, capacity 30
		entry = &deviceLimiterEntry{
			limiter: rate.NewLimiter(rate.Every(2*time.Minute), 30),
		}
		d.balanceLimit[deviceID] = entry
	}
	entry.lastSeen = now

	if entry.limiter.Allow() {
		return true, 0
	}
	return false, 2 * time.Minute
}

// AllowPrices checks if a device is permitted to request prices (60/h).
func (d *DeviceRateLimiter) AllowPrices(deviceID string) (bool, time.Duration) {
	d.mu.Lock()
	defer d.mu.Unlock()

	now := time.Now()
	entry, ok := d.priceLimit[deviceID]
	if !ok {
		evictLimiterEntries(d.priceLimit, now)
		// 60 per hour = 1 token every 1 minute, capacity 60
		entry = &deviceLimiterEntry{
			limiter: rate.NewLimiter(rate.Every(1*time.Minute), 60),
		}
		d.priceLimit[deviceID] = entry
	}
	entry.lastSeen = now

	if entry.limiter.Allow() {
		return true, 0
	}
	return false, 1 * time.Minute
}
