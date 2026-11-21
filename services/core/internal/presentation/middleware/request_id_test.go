package middleware_test

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

func TestRequestID_InjectsContextForGRPC(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.RequestID())

	var gotCtxID string
	r.GET("/ping", func(c *gin.Context) {
		gotCtxID = aigrpc.RequestIDFromContext(c.Request.Context())
		c.Status(http.StatusOK)
	})

	req := httptest.NewRequest(http.MethodGet, "/ping", nil)
	req.Header.Set("X-Request-Id", "req-trace-12345678")
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", w.Code)
	}
	if gotCtxID != "req-trace-12345678" {
		t.Fatalf("expected RequestIDFromContext=%q, got %q", "req-trace-12345678", gotCtxID)
	}
}
