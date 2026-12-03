package v1_test

import (
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

type fakeFeedbackUC struct {
	err    error
	gotReq classify.FeedbackRequest
}

func (f *fakeFeedbackUC) Submit(_ context.Context, _ classify.Caller, req classify.FeedbackRequest) error {
	f.gotReq = req
	return f.err
}

func TestFeedbackController_AcceptedUnauthorizedAndQuota(t *testing.T) {
	gin.SetMode(gin.TestMode)
	body := `{"merchant_text":"اسنپ‌فود","merchant_key":"snappfood","to_category_id":"food","taxonomy_version":1}`

	t.Run("unauthorized without device_id", func(t *testing.T) {
		r := gin.New()
		r.Use(middleware.Recovery())
		r.POST("/v1/feedback", v1.NewFeedbackController(&fakeFeedbackUC{}).Submit)
		req := httptest.NewRequest(http.MethodPost, "/v1/feedback", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
	})

	t.Run("202 accepted with Idempotency-Key", func(t *testing.T) {
		uc := &fakeFeedbackUC{}
		r := gin.New()
		r.Use(middleware.Recovery())
		r.Use(func(c *gin.Context) { c.Set("device_id", "dev-1"); c.Next() })
		r.POST("/v1/feedback", v1.NewFeedbackController(uc).Submit)
		req := httptest.NewRequest(http.MethodPost, "/v1/feedback", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Idempotency-Key", "idem-123")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusAccepted {
			t.Fatalf("expected 202, got %d: %s", w.Code, w.Body.String())
		}
		if uc.gotReq.IdempotencyKey != "idem-123" {
			t.Fatalf("expected IdempotencyKey=idem-123, got %q", uc.gotReq.IdempotencyKey)
		}
	})

	t.Run("429 on quota exceeded", func(t *testing.T) {
		uc := &fakeFeedbackUC{err: &classify.QuotaExceededError{Limit: 50, Remaining: 0, RetryAfter: time.Hour}}
		r := gin.New()
		r.Use(middleware.Recovery())
		r.Use(func(c *gin.Context) { c.Set("device_id", "dev-1"); c.Next() })
		r.POST("/v1/feedback", v1.NewFeedbackController(uc).Submit)
		req := httptest.NewRequest(http.MethodPost, "/v1/feedback", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Idempotency-Key", "idem-456")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusTooManyRequests {
			t.Fatalf("expected 429, got %d", w.Code)
		}
	})
}
