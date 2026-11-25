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

func scrape(t *testing.T, reg *observability.Registry) string {
	t.Helper()
	w := httptest.NewRecorder()
	reg.Handler().ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/metrics", nil))
	return w.Body.String()
}

func TestRegistry_ClassifyMetrics(t *testing.T) {
	reg := observability.NewRegistry()
	reg.IncClassifyPredictions("llm", 2)
	reg.IncClassifyPredictions("llm", 1)
	reg.IncClassifyPredictions("none", 4)
	reg.IncClassifyPredictions("surprise", 1) // unknown labels must not create new series
	reg.ObserveClassifyLatency(0.08)
	reg.ObserveClassifyLatency(2.0)
	reg.SetAICircuitState(2)
	reg.SetDLQDepth("core.classify.results", 7)
	reg.SetOutboxLag(12.5)

	body := scrape(t, reg)
	for _, want := range []string{
		`classify_predictions_total{level="llm"} 3`,
		`classify_predictions_total{level="none"} 5`,
		`classify_latency_seconds_bucket{le="0.1"} 1`,
		`classify_latency_seconds_bucket{le="2.5"} 2`,
		`classify_latency_seconds_bucket{le="+Inf"} 2`,
		`classify_latency_seconds_count 2`,
		`ai_circuit_state 2`,
		`outbox_lag_seconds 12.5`,
		`dlq_depth{queue="core.classify.results"} 7`,
		`# TYPE classify_predictions_total counter`,
		`# TYPE classify_latency_seconds histogram`,
		`# TYPE ai_circuit_state gauge`,
		`# TYPE dlq_depth gauge`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("want %q in /metrics\ngot:\n%s", want, body)
		}
	}
	if strings.Contains(body, `level="surprise"`) {
		t.Error("an unknown level created its own series")
	}
}

func TestRegistry_ClassifyMetricsExistBeforeFirstEvent(t *testing.T) {
	body := scrape(t, observability.NewRegistry())
	for _, want := range []string{"ai_circuit_state 0", "# TYPE classify_latency_seconds histogram", "# TYPE dlq_depth gauge", "# TYPE classify_predictions_total counter"} {
		if !strings.Contains(body, want) {
			t.Errorf("want %q before any event\ngot:\n%s", want, body)
		}
	}
}
