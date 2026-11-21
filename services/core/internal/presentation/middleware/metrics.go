package middleware

import (
	"fmt"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
)

// Metrics records HTTP request counts and durations using Gin's route template
// (c.FullPath()) to prevent high-cardinality label explosion. Unmatched routes
// are recorded under route="unmatched".
func Metrics(reg *observability.Registry) gin.HandlerFunc {
	return func(c *gin.Context) {
		if reg == nil {
			c.Next()
			return
		}
		start := time.Now()
		c.Next()

		route := c.FullPath()
		if route == "" {
			route = "unmatched"
		}
		statusClass := fmt.Sprintf("%dxx", c.Writer.Status()/100)
		reg.ObserveHTTP(c.Request.Method, route, statusClass, time.Since(start).Seconds())
	}
}
