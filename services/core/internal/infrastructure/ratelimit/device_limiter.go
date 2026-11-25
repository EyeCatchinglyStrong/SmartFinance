// Package ratelimit holds in-process rate limiters for core-api.
package ratelimit

import (
	"sync"
	"time"

	"golang.org/x/time/rate"
)

const defaultMaxEntries = 10000

// DeviceLimiter allows limit requests per window for each device, as a token
// bucket that starts full and refills evenly. State is per process, so with N
// replicas a device can send up to N times the limit; that is acceptable for
// abuse protection on cheap cached reads.
type DeviceLimiter struct {
	limit      int
	window     time.Duration
	maxEntries int
	now        func() time.Time

	mu      sync.Mutex
	devices map[string]*entry
}

type entry struct {
	lim      *rate.Limiter
	lastSeen time.Time
}

// NewDeviceLimiter creates a limiter of limit requests per window per device.
func NewDeviceLimiter(limit int, window time.Duration) *DeviceLimiter {
	return &DeviceLimiter{
		limit:      limit,
		window:     window,
		maxEntries: defaultMaxEntries,
		now:        time.Now,
		devices:    make(map[string]*entry),
	}
}

// Allow takes one token for deviceID. When there is none it reports how long
// until the next one.
func (l *DeviceLimiter) Allow(deviceID string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()

	now := l.now()
	e, ok := l.devices[deviceID]
	if !ok {
		l.evict(now)
		e = &entry{lim: rate.NewLimiter(rate.Every(l.window/time.Duration(l.limit)), l.limit)}
		l.devices[deviceID] = e
	}
	e.lastSeen = now
	if e.lim.AllowN(now, 1) {
		return true, 0
	}
	res := e.lim.ReserveN(now, 1)
	retry := res.DelayFrom(now)
	res.CancelAt(now)
	return false, retry
}

// evict keeps memory bounded: first drop devices idle for a whole window (their
// bucket would be full again anyway), then, if still full, one arbitrary entry.
func (l *DeviceLimiter) evict(now time.Time) {
	if len(l.devices) < l.maxEntries {
		return
	}
	for k, e := range l.devices {
		if now.Sub(e.lastSeen) > l.window {
			delete(l.devices, k)
		}
	}
	for k := range l.devices {
		if len(l.devices) < l.maxEntries {
			break
		}
		delete(l.devices, k)
	}
}

func (l *DeviceLimiter) size() int {
	l.mu.Lock()
	defer l.mu.Unlock()
	return len(l.devices)
}
