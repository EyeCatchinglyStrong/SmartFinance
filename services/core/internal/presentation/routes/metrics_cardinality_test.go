package routes_test

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

func TestRoutes_MetricsCardinality_OnlyTemplatesAndUnmatched(t *testing.T) {
	reg := observability.NewRegistry()
	checker := health.NewChecker(nil, nil, nil)
	engine := routes.SetupRouter(routes.RouterConfig{
		Env:          "local",
		SystemCtrl:   controllers.NewSystemController(checker),
		ExamplesCtrl: v1.NewExamplesController(examples.NewAllocateUseCase()),
		Metrics:      reg,
	})

	registered := map[string]bool{"unmatched": true}
	for _, ri := range engine.Routes() {
		registered[ri.Path] = true
	}

	requests := []struct {
		method string
		path   string
		body   string
	}{
		{http.MethodGet, "/healthz", ""},
		{http.MethodGet, "/readyz", ""},
		{http.MethodGet, "/docs", ""},
		{http.MethodPost, "/v1/_examples/money:allocate", `{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1]}`},
		{http.MethodGet, "/v1/unknown/550e8400-e29b-41d4-a716-446655440000", ""},
		{http.MethodGet, "/v1/unknown/123456789", ""},
		{http.MethodPost, "/healthz", ""},
	}

	for _, tc := range requests {
		var req *http.Request
		if tc.body != "" {
			req = httptest.NewRequest(tc.method, tc.path, strings.NewReader(tc.body))
			req.Header.Set("Content-Type", "application/json")
		} else {
			req = httptest.NewRequest(tc.method, tc.path, nil)
		}
		w := httptest.NewRecorder()
		engine.ServeHTTP(w, req)
	}

	labels := reg.RouteLabels()
	if len(labels) == 0 {
		t.Fatal("expected recorded route labels")
	}
	for _, lbl := range labels {
		if !registered[lbl] {
			t.Errorf("high-cardinality or non-template route label recorded: %q", lbl)
		}
	}
}
