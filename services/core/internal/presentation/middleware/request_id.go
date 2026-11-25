package middleware

import (
	"regexp"

	"github.com/gin-gonic/gin"

	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

var validRequestIDRegex = regexp.MustCompile(`^[A-Za-z0-9-]{8,64}$`)

// RequestID returns middleware that populates X-Request-Id from the header or generates a UUIDv7.
func RequestID() gin.HandlerFunc {
	return func(c *gin.Context) {
		reqID := c.GetHeader("X-Request-Id")
		if !validRequestIDRegex.MatchString(reqID) {
			reqID = uuidv7.New().String()
		}

		c.Set("request_id", reqID)
		c.Header("X-Request-Id", reqID)
		c.Request = c.Request.WithContext(aigrpc.WithRequestID(c.Request.Context(), reqID))

		c.Next()
	}
}
