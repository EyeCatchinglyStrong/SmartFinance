package ratelimit

import (
	"testing"
	"time"
)

func TestDeviceLimiterAllowsLimitThenDenies(t *testing.T) {
	l := NewDeviceLimiter(3, time.Hour)
	for i := 0; i < 3; i++ {
		if ok, _ := l.Allow("dev-1"); !ok {
			t.Fatalf("request %d denied, want allowed", i+1)
		}
	}
	ok, retry := l.Allow("dev-1")
	if ok {
		t.Fatal("4th request allowed, want denied")
	}
	if retry <= 0 || retry > time.Hour {
		t.Errorf("retry after = %v, want within the hour", retry)
	}
}

func TestDeviceLimiterIsPerDevice(t *testing.T) {
	l := NewDeviceLimiter(1, time.Hour)
	if ok, _ := l.Allow("a"); !ok {
		t.Fatal("a denied")
	}
	if ok, _ := l.Allow("b"); !ok {
		t.Error("b denied because a used its budget")
	}
}

func TestDeviceLimiterRefills(t *testing.T) {
	now := time.Date(2026, 11, 25, 10, 0, 0, 0, time.UTC)
	l := NewDeviceLimiter(60, time.Hour)
	l.now = func() time.Time { return now }
	for i := 0; i < 60; i++ {
		l.Allow("d")
	}
	if ok, _ := l.Allow("d"); ok {
		t.Fatal("61st allowed")
	}
	now = now.Add(61 * time.Second) // one token per minute
	if ok, _ := l.Allow("d"); !ok {
		t.Error("no token after a minute")
	}
}

func TestDeviceLimiterBoundsMemory(t *testing.T) {
	l := NewDeviceLimiter(1, time.Hour)
	l.maxEntries = 100
	for i := 0; i < 1000; i++ {
		l.Allow(string(rune('A'+i%26)) + time.Duration(i).String())
	}
	if n := l.size(); n > 100 {
		t.Errorf("entries = %d, want at most 100", n)
	}
}
