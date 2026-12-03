package v1_test

import (
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
)

type fakeSearchUC struct {
	resp *search.InterpretResponse
	err  error
}

func (f *fakeSearchUC) Execute(context.Context, search.InterpretRequest) (*search.InterpretResponse, error) {
	return f.resp, f.err
}

func TestSearchController_Interpret(t *testing.T) {
	gin.SetMode(gin.TestMode)
	body := `{"query":"قهوه","locale":"fa","today_jalali":"1405-08-15","taxonomy_version":1}`

	t.Run("200 ok", func(t *testing.T) {
		uc := &fakeSearchUC{resp: &search.InterpretResponse{
			Filter:        search.InterpretFilter{CategoryIDs: []string{"food.cafe"}, Merchants: []search.InterpretMerchant{}, TextTerms: []string{"قهوه"}},
			ExplanationFA: "کافه",
			Confidence:    0.85,
		}}
		r := gin.New()
		r.Use(middleware.Recovery())
		r.Use(func(c *gin.Context) { c.Set("device_id", "dev-1"); c.Next() })
		r.POST("/v1/search/interpret", v1.NewSearchController(uc).Interpret)
		req := httptest.NewRequest(http.MethodPost, "/v1/search/interpret", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("503 when AI unavailable", func(t *testing.T) {
		uc := &fakeSearchUC{err: search.ErrSearchUnavailable}
		r := gin.New()
		r.Use(middleware.Recovery())
		r.Use(func(c *gin.Context) { c.Set("device_id", "dev-1"); c.Next() })
		r.POST("/v1/search/interpret", v1.NewSearchController(uc).Interpret)
		req := httptest.NewRequest(http.MethodPost, "/v1/search/interpret", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusServiceUnavailable {
			t.Fatalf("expected 503, got %d", w.Code)
		}
	})
}
