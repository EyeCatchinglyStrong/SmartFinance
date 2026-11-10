package routes_test

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

func newTestRouter(env string) http.Handler {
	checker := health.NewChecker(nil, nil)
	sysCtrl := controllers.NewSystemController(checker)
	allocUC := examples.NewAllocateUseCase()
	exCtrl := v1.NewExamplesController(allocUC)

	return routes.SetupRouter(routes.RouterConfig{
		Env:          env,
		SystemCtrl:   sysCtrl,
		ExamplesCtrl: exCtrl,
	})
}

func TestRoutes_UnknownRoute_Returns404Problem(t *testing.T) {
	router := newTestRouter("local")

	req, _ := http.NewRequest(http.MethodGet, "/nope", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusNotFound {
		t.Fatalf("expected 404, got %d", w.Code)
	}

	contentType := w.Header().Get("Content-Type")
	if !strings.Contains(contentType, controllers.ContentTypeProblemJSON) {
		t.Errorf("expected Content-Type application/problem+json, got %q", contentType)
	}

	var prob controllers.ProblemDocument
	if err := json.Unmarshal(w.Body.Bytes(), &prob); err != nil {
		t.Fatalf("failed to decode problem document: %v", err)
	}

	if prob.Type != "https://smartfinance.ir/problems/not-found" {
		t.Errorf("expected type 'https://smartfinance.ir/problems/not-found', got %q", prob.Type)
	}
	if prob.RequestID == "" {
		t.Errorf("expected request_id in problem document to be non-empty")
	}
}

func TestRoutes_WrongMethod_Returns405Problem(t *testing.T) {
	router := newTestRouter("local")

	// /healthz only accepts GET
	req, _ := http.NewRequest(http.MethodPost, "/healthz", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusMethodNotAllowed {
		t.Fatalf("expected 405, got %d", w.Code)
	}

	contentType := w.Header().Get("Content-Type")
	if !strings.Contains(contentType, controllers.ContentTypeProblemJSON) {
		t.Errorf("expected Content-Type application/problem+json, got %q", contentType)
	}

	var prob controllers.ProblemDocument
	if err := json.Unmarshal(w.Body.Bytes(), &prob); err != nil {
		t.Fatalf("failed to decode problem document: %v", err)
	}

	if prob.Type != "https://smartfinance.ir/problems/method-not-allowed" {
		t.Errorf("expected type 'https://smartfinance.ir/problems/method-not-allowed', got %q", prob.Type)
	}
}

func TestRoutes_ProductionEnv_DisablesDocsAndExamples(t *testing.T) {
	router := newTestRouter("production")

	// 1. /docs should return 404 problem document
	req, _ := http.NewRequest(http.MethodGet, "/docs", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusNotFound {
		t.Errorf("expected 404 for /docs in production, got %d", w.Code)
	}

	// 2. /v1/_examples/money:allocate should return 404 problem document
	body := strings.NewReader(`{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1,1]}`)
	req2, _ := http.NewRequest(http.MethodPost, "/v1/_examples/money:allocate", body)
	req2.Header.Set("Content-Type", "application/json")
	w2 := httptest.NewRecorder()
	router.ServeHTTP(w2, req2)

	if w2.Code != http.StatusNotFound {
		t.Errorf("expected 404 for /v1/_examples/money:allocate in production, got %d", w2.Code)
	}
}

func TestRoutes_NonProductionEnv_ServesDocsAndExamples(t *testing.T) {
	envs := []string{"local", "ci", "staging"}

	for _, env := range envs {
		t.Run("env_"+env, func(t *testing.T) {
			router := newTestRouter(env)

			// 1. /docs returns 200
			req, _ := http.NewRequest(http.MethodGet, "/docs", nil)
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			if w.Code != http.StatusOK {
				t.Errorf("[%s] expected 200 for /docs, got %d", env, w.Code)
			}

			// 2. /docs/openapi.yaml returns 200
			reqYAML, _ := http.NewRequest(http.MethodGet, "/docs/openapi.yaml", nil)
			wYAML := httptest.NewRecorder()
			router.ServeHTTP(wYAML, reqYAML)

			if wYAML.Code != http.StatusOK {
				t.Errorf("[%s] expected 200 for /docs/openapi.yaml, got %d", env, wYAML.Code)
			}

			// 3. /v1/_examples/money:allocate is served (returns 200 for valid payload)
			body := strings.NewReader(`{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1,1]}`)
			reqEx, _ := http.NewRequest(http.MethodPost, "/v1/_examples/money:allocate", body)
			reqEx.Header.Set("Content-Type", "application/json")
			wEx := httptest.NewRecorder()
			router.ServeHTTP(wEx, reqEx)

			if wEx.Code != http.StatusOK {
				t.Errorf("[%s] expected 200 for /v1/_examples/money:allocate, got %d", env, wEx.Code)
			}
		})
	}
}
