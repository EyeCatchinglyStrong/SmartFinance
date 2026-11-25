package middleware_test

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

func TestMetricsMiddleware_RouteTemplateUnmatchedAndStatusClasses(t *testing.T) {
	gin.SetMode(gin.TestMode)
	reg := observability.NewRegistry()

	r := gin.New()
	r.Use(middleware.Metrics(reg))
	r.GET("/v1/spaces/:id/settlements", func(c *gin.Context) {
		c.Status(http.StatusOK)
	})
	r.GET("/v1/fail", func(c *gin.Context) {
		c.Status(http.StatusInternalServerError)
	})

	// 1. Parameterized route uses template, never raw ID
	w1 := httptest.NewRecorder()
	r.ServeHTTP(w1, httptest.NewRequest(http.MethodGet, "/v1/spaces/550e8400-e29b-41d4-a716-446655440000/settlements", nil))

	// 2. Unmatched route uses "unmatched", never raw path
	w2 := httptest.NewRecorder()
	r.ServeHTTP(w2, httptest.NewRequest(http.MethodGet, "/nope/secret-id-999", nil))

	// 3. 500 uses status_class="5xx"
	w3 := httptest.NewRecorder()
	r.ServeHTTP(w3, httptest.NewRequest(http.MethodGet, "/v1/fail", nil))

	wMetrics := httptest.NewRecorder()
	reg.Handler().ServeHTTP(wMetrics, httptest.NewRequest(http.MethodGet, "/metrics", nil))
	body := wMetrics.Body.String()

	if strings.Contains(body, "550e8400") || strings.Contains(body, "secret-id-999") {
		t.Fatalf("raw ID leaked into metrics labels:\n%s", body)
	}
	for _, want := range []string{
		`http_requests_total{method="GET",route="/v1/spaces/:id/settlements",status_class="2xx"} 1`,
		`http_requests_total{method="GET",route="unmatched",status_class="4xx"} 1`,
		`http_requests_total{method="GET",route="/v1/fail",status_class="5xx"} 1`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("expected %q in metrics output:\n%s", want, body)
		}
	}
}
