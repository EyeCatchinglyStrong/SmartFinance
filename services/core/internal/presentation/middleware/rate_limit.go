package middleware

import (
	"net/http"
	"strconv"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
)

// RateLimitPolicy configures a fixed-window rate limiter for auth endpoints (005/T007, FR-051).
type RateLimitPolicy struct {
	Limit  int
	Window time.Duration
	KeyFn  func(*gin.Context) string
	Now    func() time.Time
}

type rateWindow struct {
	count   int
	resetAt time.Time
}

// RateLimit enforces a per-key limit, emits RateLimit-* headers, and returns
// RFC 7807 429 rate-limited with Retry-After when exceeded.
func RateLimit(policy RateLimitPolicy) gin.HandlerFunc {
	if policy.Limit <= 0 {
		policy.Limit = 60
	}
	if policy.Window <= 0 {
		policy.Window = time.Minute
	}
	if policy.KeyFn == nil {
		policy.KeyFn = func(c *gin.Context) string { return ClientIP(c.Request) }
	}
	if policy.Now == nil {
		policy.Now = time.Now
	}

	var mu sync.Mutex
	buckets := make(map[string]*rateWindow)

	return func(c *gin.Context) {
		key := policy.KeyFn(c)
		now := policy.Now().UTC()

		mu.Lock()
		b, ok := buckets[key]
		if !ok || !now.Before(b.resetAt) {
			b = &rateWindow{count: 0, resetAt: now.Add(policy.Window)}
			buckets[key] = b
		}
		b.count++
		remaining := policy.Limit - b.count
		if remaining < 0 {
			remaining = 0
		}
		resetSec := int(b.resetAt.Sub(now).Seconds())
		if resetSec < 1 {
			resetSec = 1
		}
		allowed := b.count <= policy.Limit
		mu.Unlock()

		c.Header("RateLimit-Limit", strconv.Itoa(policy.Limit))
		c.Header("RateLimit-Remaining", strconv.Itoa(remaining))
		c.Header("RateLimit-Reset", strconv.Itoa(resetSec))

		if !allowed {
			c.Header("Retry-After", strconv.Itoa(resetSec))
			writeProblem(c, http.StatusTooManyRequests, "rate-limited", "too many requests")
			return
		}
		c.Next()
	}
}
