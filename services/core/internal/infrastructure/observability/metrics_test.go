package observability_test

import (
	"database/sql"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
)

func TestRegistry_ExposesPrometheusMetrics(t *testing.T) {
	reg := observability.NewRegistry()
	reg.ObserveHTTP("GET", "/v1/crypto/prices", "2xx", 0.042)
	reg.ObserveHTTP("POST", "/v1/spaces/:id/settlements", "4xx", 0.008)
	reg.ObserveGRPC("Classify", "OK", 0.12)
	reg.IncRedis("get", "hit")
	reg.SetOutboxStats(3, 1.5)
	reg.SetDBStatsProvider(func() sql.DBStats {
		return sql.DBStats{OpenConnections: 5, InUse: 2, Idle: 3}
	})

	req := httptest.NewRequest(http.MethodGet, "/metrics", nil)
	w := httptest.NewRecorder()
	reg.Handler().ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", w.Code)
	}
	body := w.Body.String()
	for _, want := range []string{
		`http_requests_total{method="GET",route="/v1/crypto/prices",status_class="2xx"} 1`,
		`http_request_duration_seconds_bucket{method="GET",route="/v1/crypto/prices",status_class="2xx",le="0.05"} 1`,
		`http_request_duration_seconds_bucket{method="GET",route="/v1/crypto/prices",status_class="2xx",le="+Inf"} 1`,
		`db_pool_open_connections 5`,
		`db_pool_in_use_connections 2`,
		`db_pool_idle_connections 3`,
		`redis_commands_total{op="get",status="hit"} 1`,
		`outbox_pending_events 3`,
		`outbox_lag_seconds 1.5`,
		`grpc_client_requests_total{code="OK",method="Classify"} 1`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("expected /metrics output to contain %q\ngot:\n%s", want, body)
		}
	}
}

func TestNewInternalServer_PprofToggle(t *testing.T) {
	reg := observability.NewRegistry()

	srvOff := observability.NewInternalServer(":0", reg, false)
	wOff := httptest.NewRecorder()
	srvOff.Handler.ServeHTTP(wOff, httptest.NewRequest(http.MethodGet, "/debug/pprof/", nil))
	if wOff.Code != http.StatusNotFound {
		t.Errorf("expected 404 for /debug/pprof/ when disabled, got %d", wOff.Code)
	}

	srvOn := observability.NewInternalServer(":0", reg, true)
	wOn := httptest.NewRecorder()
	srvOn.Handler.ServeHTTP(wOn, httptest.NewRequest(http.MethodGet, "/debug/pprof/", nil))
	if wOn.Code != http.StatusOK {
		t.Errorf("expected 200 for /debug/pprof/ when enabled, got %d", wOn.Code)
	}
}
