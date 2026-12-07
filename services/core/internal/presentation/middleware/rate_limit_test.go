package middleware_test

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

func TestRateLimitAndClientIP(t *testing.T) {
	gin.SetMode(gin.TestMode)
	now := time.Date(2026, 12, 4, 12, 0, 0, 0, time.UTC)

	r := gin.New()
	r.Use(middleware.RateLimit(middleware.RateLimitPolicy{
		Limit:  2,
		Window: time.Minute,
		Now:    func() time.Time { return now },
	}))
	r.GET("/ping", func(c *gin.Context) {
		c.String(http.StatusOK, middleware.ClientIP(c.Request))
	})

	for i := 0; i < 2; i++ {
		w := httptest.NewRecorder()
		req := httptest.NewRequest(http.MethodGet, "/ping", nil)
		req.Header.Set("X-Forwarded-For", "198.51.100.10, 10.0.0.1")
		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK || w.Body.String() != "198.51.100.10" {
			t.Fatalf("req %d: status=%d body=%q", i, w.Code, w.Body.String())
		}
		if w.Header().Get("RateLimit-Limit") != "2" {
			t.Fatalf("missing RateLimit-Limit header")
		}
	}

	// 3rd request within window -> 429 with Retry-After
	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/ping", nil)
	req.Header.Set("X-Forwarded-For", "198.51.100.10")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") == "" {
		t.Fatalf("expected 429 with Retry-After, got status=%d retry=%q", w.Code, w.Header().Get("Retry-After"))
	}

	// Window expires -> allowed again
	now = now.Add(61 * time.Second)
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/ping", nil)
	req.RemoteAddr = "192.0.2.5:4321"
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK || w.Body.String() != "192.0.2.5" {
		t.Fatalf("expected 200 after window reset, got %d %q", w.Code, w.Body.String())
	}
}
