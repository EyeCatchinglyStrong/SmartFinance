package clock_test

import (
	"sync"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/clock"
)

func TestRealClock_ReturnsUTC(t *testing.T) {
	var c clock.Clock = clock.RealClock{}
	before := time.Now().UTC()
	now := c.Now()
	after := time.Now().UTC()

	if now.Location() != time.UTC {
		t.Fatalf("expected UTC location, got %v", now.Location())
	}
	if now.Before(before) || now.After(after) {
		t.Fatalf("RealClock.Now() = %v outside [%v, %v]", now, before, after)
	}
}

func TestFakeClock_SetAndAdvance(t *testing.T) {
	tehran := time.FixedZone("IRST", 3*3600+30*60)
	initial := time.Date(2026, 3, 21, 12, 0, 0, 0, tehran)

	fc := clock.NewFakeClock(initial)
	var c clock.Clock = fc

	if got := c.Now(); !got.Equal(initial) || got.Location() != time.UTC {
		t.Fatalf("initial Now() = %v (loc=%v), want %v UTC", got, got.Location(), initial.UTC())
	}

	fc.Advance(90 * time.Minute)
	wantAdvanced := initial.UTC().Add(90 * time.Minute)
	if got := c.Now(); !got.Equal(wantAdvanced) {
		t.Fatalf("after Advance(90m): got %v, want %v", got, wantAdvanced)
	}

	next := time.Date(2026, 4, 1, 0, 0, 0, 0, tehran)
	fc.Set(next)
	if got := c.Now(); !got.Equal(next) || got.Location() != time.UTC {
		t.Fatalf("after Set(): got %v (loc=%v), want %v UTC", got, got.Location(), next.UTC())
	}
}

func TestFakeClock_ConcurrentSafe(t *testing.T) {
	fc := clock.NewFakeClock(time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC))
	var wg sync.WaitGroup
	for i := 0; i < 16; i++ {
		wg.Add(1)
		go func(idx int) {
			defer wg.Done()
			for j := 0; j < 50; j++ {
				fc.Advance(time.Second)
				_ = fc.Now()
				if idx%4 == 0 {
					fc.Set(time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC))
				}
			}
		}(i)
	}
	wg.Wait()
}
