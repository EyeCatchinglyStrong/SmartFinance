package middleware

import (
	"log/slog"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
)

var healthPaths = map[string]bool{
	"/live":    true,
	"/ready":   true,
	"/health":  true,
	"/healthz": true,
	"/readyz":  true,
}

// AccessLog returns middleware that logs incoming requests with structured fields.
// Successful requests to health check endpoints are skipped per FR-052.
func AccessLog() gin.HandlerFunc {
	return func(c *gin.Context) {
		start := time.Now()
		path := c.Request.URL.Path

		c.Next()

		status := c.Writer.Status()
		// Skip access log for successful health requests
		if status < 400 && healthPaths[path] {
			return
		}

		duration := time.Since(start)
		reqID := controllers.GetRequestID(c)

		route := c.FullPath()
		if route == "" {
			route = path
		}

		slog.Info("http_request",
			"method", c.Request.Method,
			"path", path,
			"route", route,
			"status", status,
			"duration_ms", duration.Milliseconds(),
			"request_id", reqID,
			"ip", c.ClientIP(),
		)
	}
}
