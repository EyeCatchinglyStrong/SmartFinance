package clock

import (
	"sync"
	"time"
)

// Clock provides the current time in UTC.
type Clock interface {
	Now() time.Time
}

// RealClock returns the current system wall-clock time in UTC.
type RealClock struct{}

// Now returns time.Now().UTC().
func (RealClock) Now() time.Time {
	return time.Now().UTC()
}

// FakeClock is a deterministic, thread-safe Clock for tests.
type FakeClock struct {
	mu  sync.RWMutex
	now time.Time
}

// NewFakeClock creates a FakeClock initialized to initial.UTC().
func NewFakeClock(initial time.Time) *FakeClock {
	return &FakeClock{now: initial.UTC()}
}

// Now returns the fake clock's current time in UTC.
func (f *FakeClock) Now() time.Time {
	f.mu.RLock()
	defer f.mu.RUnlock()
	return f.now
}

// Set updates the fake clock to t.UTC().
func (f *FakeClock) Set(t time.Time) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.now = t.UTC()
}

// Advance moves the fake clock forward by d.
func (f *FakeClock) Advance(d time.Duration) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.now = f.now.Add(d)
}
