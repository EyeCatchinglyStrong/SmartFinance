package crypto

import (
	"testing"
)

func TestDeviceRateLimiter(t *testing.T) {
	limiter := NewDeviceRateLimiter()

	// 1. Balance limit allows up to 30 requests
	for i := 0; i < 30; i++ {
		allowed, _ := limiter.AllowBalances("device-1")
		if !allowed {
			t.Fatalf("expected request %d to be allowed", i)
		}
	}

	// 31st request should be rejected
	allowed, retryAfter := limiter.AllowBalances("device-1")
	if allowed {
		t.Fatalf("expected 31st request to be rejected")
	}
	if retryAfter <= 0 {
		t.Fatalf("expected positive retryAfter duration")
	}

	// Another device should still be allowed
	allowed2, _ := limiter.AllowBalances("device-2")
	if !allowed2 {
		t.Fatalf("expected device-2 to be allowed")
	}

	// 2. Price limit allows up to 60 requests
	for i := 0; i < 60; i++ {
		allowed, _ := limiter.AllowPrices("device-1")
		if !allowed {
			t.Fatalf("expected price request %d to be allowed", i)
		}
	}

	// 61st request should be rejected
	allowedP, retryAfterP := limiter.AllowPrices("device-1")
	if allowedP {
		t.Fatalf("expected 61st price request to be rejected")
	}
	if retryAfterP <= 0 {
		t.Fatalf("expected positive retryAfter duration")
	}
}
