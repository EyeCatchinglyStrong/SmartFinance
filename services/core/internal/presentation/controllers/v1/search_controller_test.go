package v1_test

import (
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/ratelimit"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
)

type fakeSearchUC struct {
	resp  *search.InterpretResponse
	err   error
	calls int
}

func (f *fakeSearchUC) Execute(context.Context, search.InterpretRequest) (*search.InterpretResponse, error) {
	f.calls++
	return f.resp, f.err
}

func interpret(uc *fakeSearchUC, limiter v1.DeviceLimiter) func(device string) *httptest.ResponseRecorder {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.Recovery())
	r.Use(func(c *gin.Context) { c.Set("device_id", c.GetHeader("X-Test-Device")); c.Next() })
	r.POST("/v1/search/interpret", v1.NewSearchController(uc, limiter).Interpret)
	return func(device string) *httptest.ResponseRecorder {
		body := `{"query":"قهوه","locale":"fa","today_jalali":"1405-08-15","taxonomy_version":1}`
		req := httptest.NewRequest(http.MethodPost, "/v1/search/interpret", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("X-Test-Device", device)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		return w
	}
}

func TestSearchController_Interpret(t *testing.T) {
	t.Run("200 ok", func(t *testing.T) {
		uc := &fakeSearchUC{resp: &search.InterpretResponse{
			Filter:        search.InterpretFilter{CategoryIDs: []string{"food.cafe"}, Merchants: []search.InterpretMerchant{}, TextTerms: []string{}},
			ExplanationFA: "کافه",
			Confidence:    0.85,
		}}
		if w := interpret(uc, nil)("dev-1"); w.Code != http.StatusOK || !strings.Contains(w.Body.String(), `"food.cafe"`) {
			t.Fatalf("got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("401 without a device or a user", func(t *testing.T) {
		uc := &fakeSearchUC{}
		if w := interpret(uc, nil)(""); w.Code != http.StatusUnauthorized || uc.calls != 0 {
			t.Fatalf("got %d after %d calls, want 401 and none", w.Code, uc.calls)
		}
	})

	t.Run("503 search-unavailable when the AI service cannot answer", func(t *testing.T) {
		w := interpret(&fakeSearchUC{err: search.ErrSearchUnavailable}, nil)("dev-1")
		if w.Code != http.StatusServiceUnavailable || !strings.Contains(w.Body.String(), "search-unavailable") {
			t.Fatalf("got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("429 for the device that is over its limit", func(t *testing.T) {
		uc := &fakeSearchUC{resp: &search.InterpretResponse{}}
		ask := interpret(uc, ratelimit.NewDeviceLimiter(2, time.Hour))
		for range 2 {
			if w := ask("dev-1"); w.Code != http.StatusOK {
				t.Fatalf("got %d within the limit", w.Code)
			}
		}
		w := ask("dev-1")
		if w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") == "" {
			t.Fatalf("got %d, Retry-After %q, want 429 and a time", w.Code, w.Header().Get("Retry-After"))
		}
		if w := ask("dev-2"); w.Code != http.StatusOK {
			t.Fatalf("another device got %d", w.Code)
		}
		// A refused call must not cost an LLM answer.
		if uc.calls != 3 {
			t.Fatalf("the use case ran %d times, want 3", uc.calls)
		}
	})
}
