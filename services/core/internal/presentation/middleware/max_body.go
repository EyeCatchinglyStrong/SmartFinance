package middleware

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// DefaultMaxBodyBytes is the default 1 MiB request body limit for core-api.
const DefaultMaxBodyBytes int64 = 1 << 20

// MaxBodyBytes wraps c.Request.Body with http.MaxBytesReader to prevent
// unbounded request body reads (DoS protection).
func MaxBodyBytes(limit int64) gin.HandlerFunc {
	return MaxBodyBytesWithOverrides(limit, nil)
}

// MaxBodyBytesWithOverrides is MaxBodyBytes with a larger limit for named
// paths. The wrapper is applied once, in the global chain, so a route cannot
// lift its own limit afterwards: an endpoint that legitimately carries more
// than the default has to be listed here. Only exact paths match, and an
// override of zero or less is ignored, so a typo makes the default apply
// rather than removing the bound.
func MaxBodyBytesWithOverrides(limit int64, overrides map[string]int64) gin.HandlerFunc {
	return func(c *gin.Context) {
		effective := limit
		if over, ok := overrides[c.Request.URL.Path]; ok && over > 0 {
			effective = over
		}
		if c.Request.Body != nil && effective > 0 {
			c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, effective)
		}
		c.Next()
	}
}
