package routes_test

import (
	"bytes"
	"encoding/json"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

func newTestRouter(env string) http.Handler {
	checker := health.NewChecker(nil, nil, nil)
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

func TestRoutes_AccessLogLogsErrorsAndEnforcesMaxBodyBytes(t *testing.T) {
	var buf bytes.Buffer
	prev := slog.Default()
	slog.SetDefault(slog.New(slog.NewJSONHandler(&buf, nil)))
	t.Cleanup(func() { slog.SetDefault(prev) })

	router := newTestRouter("local")
	router.(*gin.Engine).GET("/boom", func(c *gin.Context) { panic("boom") })

	// 1. 422 from Receive[T] must be logged by AccessLog
	req422, _ := http.NewRequest(http.MethodPost, "/v1/_examples/money:allocate", strings.NewReader(`{}`))
	req422.Header.Set("Content-Type", "application/json")
	w422 := httptest.NewRecorder()
	router.ServeHTTP(w422, req422)
	if w422.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d", w422.Code)
	}

	// 2. 500 from Recovery must be logged by AccessLog
	req500, _ := http.NewRequest(http.MethodGet, "/boom", nil)
	w500 := httptest.NewRecorder()
	router.ServeHTTP(w500, req500)
	if w500.Code != http.StatusInternalServerError {
		t.Fatalf("expected 500, got %d", w500.Code)
	}

	logs := buf.String()
	if !strings.Contains(logs, `"status":422`) {
		t.Errorf("expected AccessLog to log status 422, got logs: %s", logs)
	}
	if !strings.Contains(logs, `"status":500`) {
		t.Errorf("expected AccessLog to log status 500, got logs: %s", logs)
	}

	// 3. Body > 1 MiB must return RFC 7807 413 Payload Too Large
	oversized := strings.Repeat("a", (1<<20)+10)
	req413, _ := http.NewRequest(http.MethodPost, "/v1/_examples/money:allocate", strings.NewReader(`{"pad":"`+oversized+`"}`))
	req413.Header.Set("Content-Type", "application/json")
	w413 := httptest.NewRecorder()
	router.ServeHTTP(w413, req413)
	if w413.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("expected 413 for >1 MiB body, got %d (%s)", w413.Code, w413.Body.String())
	}
	if !strings.Contains(w413.Header().Get("Content-Type"), "application/problem+json") {
		t.Errorf("expected application/problem+json, got %q", w413.Header().Get("Content-Type"))
	}
}

func TestRoutes_LocalizedRFC7807Details(t *testing.T) {
	router := newTestRouter("local")

	t.Run("404 uses localized not-found-detail in fa and en", func(t *testing.T) {
		for _, tc := range []struct {
			lang       string
			wantDetail string
		}{
			{"fa", "منبع درخواستی در سرور پیدا نشد."},
			{"en", "The requested resource was not found on the server."},
		} {
			req, _ := http.NewRequest(http.MethodGet, "/missing", nil)
			req.Header.Set("Accept-Language", tc.lang)
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			var doc controllers.ProblemDocument
			if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
				t.Fatalf("unmarshal 404: %v", err)
			}
			if doc.Detail != tc.wantDetail {
				t.Errorf("[%s] 404 detail = %q, want %q", tc.lang, doc.Detail, tc.wantDetail)
			}
		}
	})

	t.Run("405 uses localized method-not-allowed-detail in fa and en", func(t *testing.T) {
		for _, tc := range []struct {
			lang       string
			wantDetail string
		}{
			{"fa", "متد HTTP استفاده شده برای این مسیر پشتیبانی نمی‌شود."},
			{"en", "The HTTP method is not supported for this route."},
		} {
			req, _ := http.NewRequest(http.MethodPost, "/healthz", nil)
			req.Header.Set("Accept-Language", tc.lang)
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			var doc controllers.ProblemDocument
			if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
				t.Fatalf("unmarshal 405: %v", err)
			}
			if doc.Detail != tc.wantDetail {
				t.Errorf("[%s] 405 detail = %q, want %q", tc.lang, doc.Detail, tc.wantDetail)
			}
		}
	})

	t.Run("422 uses localized validation-failed-detail, oneof, and slice min in fa", func(t *testing.T) {
		body := `{"total":{"amount_minor":"1000","currency":"EUR"},"ratios":[]}`
		req, _ := http.NewRequest(http.MethodPost, "/v1/_examples/money:allocate", strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Accept-Language", "fa")
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422, got %d", w.Code)
		}
		var doc controllers.ProblemDocument
		if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
			t.Fatalf("unmarshal 422: %v", err)
		}
		if doc.Detail != "یک یا چند فیلد ارسالی معتبر نیست." {
			t.Errorf("422 detail = %q, want Persian validation-failed-detail", doc.Detail)
		}
		for _, p := range doc.InvalidParams {
			if strings.Contains(p.Reason, "failed validation for oneof") {
				t.Errorf("untranslated oneof in invalid_params: %+v", p)
			}
			if p.Name == "ratios" && strings.Contains(p.Reason, "کاراکتر") {
				t.Errorf("slice min used character wording instead of item wording: %+v", p)
			}
		}
	})
}

func TestRoutes_SpacesAndAccountMounted(t *testing.T) {
	reg := observability.NewRegistry()
	router := routes.SetupRouter(routes.RouterConfig{
		Env:         "local",
		AccountCtrl: v1.NewAccountController(nil, nil),
		SpacesCtrl:  v1.NewSpacesController(nil, nil, nil),
		Metrics:     reg,
	})
	for _, tc := range []struct {
		method string
		path   string
	}{
		{http.MethodDelete, "/v1/me"},
		{http.MethodGet, "/v1/spaces"},
		{http.MethodGet, "/v1/spaces/not-a-uuid"},
	} {
		req, _ := http.NewRequest(tc.method, tc.path, nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
		if w.Code == http.StatusNotFound && tc.path == "/v1/me" {
			t.Fatalf("expected /v1/me route to be mounted, got 404")
		}
	}
}

func TestRoutes_Classify_RegisteredOnlyWithController(t *testing.T) {
	post := func(h http.Handler) int {
		req, _ := http.NewRequest(http.MethodPost, "/v1/classify", strings.NewReader("{}"))
		w := httptest.NewRecorder()
		h.ServeHTTP(w, req)
		return w.Code
	}

	without := routes.SetupRouter(routes.RouterConfig{Env: "local"})
	if got := post(without); got != http.StatusNotFound {
		t.Errorf("without a controller: status = %d, want 404", got)
	}

	with := routes.SetupRouter(routes.RouterConfig{Env: "local", ClassifyCtrl: v1.NewClassifyController(nil)})
	// No device token, so the controller answers 401 before it reaches the use case.
	if got := post(with); got != http.StatusUnauthorized {
		t.Errorf("with a controller: status = %d, want 401", got)
	}
}

func TestRoutes_MerchantDictionary_RegisteredOnlyWithController(t *testing.T) {
	get := func(h http.Handler) int {
		req, _ := http.NewRequest(http.MethodGet, "/v1/catalog/merchant-dictionary", nil)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, req)
		return w.Code
	}

	if got := get(routes.SetupRouter(routes.RouterConfig{Env: "local"})); got != http.StatusNotFound {
		t.Errorf("without a controller: status = %d, want 404", got)
	}
	with := routes.SetupRouter(routes.RouterConfig{Env: "local", DictionaryCtrl: v1.NewCatalogDictionaryController(nil)})
	// No identity, so the controller answers 401 before it reaches the use case.
	if got := get(with); got != http.StatusUnauthorized {
		t.Errorf("with a controller: status = %d, want 401", got)
	}
}

func TestRoutes_Catalog_RegisteredOnlyWithController(t *testing.T) {
	get := func(h http.Handler, path string) int {
		req, _ := http.NewRequest(http.MethodGet, path, nil)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, req)
		return w.Code
	}
	without := routes.SetupRouter(routes.RouterConfig{Env: "local"})
	with := routes.SetupRouter(routes.RouterConfig{Env: "local", CatalogCtrl: v1.NewCatalogController(nil, nil, nil)})
	for _, p := range []string{"/v1/catalog/taxonomy", "/v1/catalog/templates"} {
		if got := get(without, p); got != http.StatusNotFound {
			t.Errorf("%s without a controller: %d, want 404", p, got)
		}
		// No device token, so the controller answers 401 before it reaches a use case.
		if got := get(with, p); got != http.StatusUnauthorized {
			t.Errorf("%s with a controller: %d, want 401", p, got)
		}
	}
}

func TestRoutes_SentryTestError_ReportsOnceAndOnlyOutsideProduction(t *testing.T) {
	var calls int
	var gotMsg, gotRoute string
	middleware.SetPanicReporter(func(rec any, _ string, route string) {
		calls++
		gotRoute = route
		if err, ok := rec.(error); ok {
			gotMsg = err.Error()
		}
	})
	t.Cleanup(func() { middleware.SetPanicReporter(nil) })

	get := func(env string) int {
		h := routes.SetupRouter(routes.RouterConfig{Env: env, ExamplesCtrl: v1.NewExamplesController(examples.NewAllocateUseCase())})
		req, _ := http.NewRequest(http.MethodGet, "/v1/_examples/error", nil)
		w := httptest.NewRecorder()
		h.ServeHTTP(w, req)
		return w.Code
	}

	if got := get("local"); got != http.StatusInternalServerError {
		t.Fatalf("local: status = %d, want 500", got)
	}
	if calls != 1 || gotRoute != "/v1/_examples/error" || !strings.HasPrefix(gotMsg, "Sentry test error ") {
		t.Errorf("reporter calls = %d, route = %q, message = %q; want one report with the route template and a 'Sentry test error' message", calls, gotRoute, gotMsg)
	}

	calls = 0
	for _, env := range []string{"production", "prod"} {
		if got := get(env); got != http.StatusNotFound || calls != 0 {
			t.Errorf("%s: status = %d, reports = %d, want 404 and no report", env, got, calls)
		}
	}
}
