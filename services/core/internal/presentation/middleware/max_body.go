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
	return func(c *gin.Context) {
		if c.Request.Body != nil && limit > 0 {
			c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, limit)
		}
		c.Next()
	}
}
