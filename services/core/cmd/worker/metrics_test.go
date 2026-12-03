package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
)

func TestRelayConfigReportsLagToTheRegistry(t *testing.T) {
	reg := observability.NewRegistry()
	cfg := relayConfig(reg)
	if cfg.OnLag == nil {
		t.Fatal("relayConfig has no OnLag")
	}
	cfg.OnLag(42*time.Second + 500*time.Millisecond)

	w := httptest.NewRecorder()
	reg.Handler().ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/metrics", nil))
	if !strings.Contains(w.Body.String(), "outbox_lag_seconds 42.5") {
		t.Errorf("want outbox_lag_seconds 42.5 in /metrics, got:\n%s", w.Body.String())
	}
}

func TestRelayConfigWithoutRegistryIsSafe(t *testing.T) {
	cfg := relayConfig(nil)
	if cfg.OnLag != nil {
		cfg.OnLag(time.Second) // must not panic
	}
}
