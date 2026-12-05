package wire_test

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/wire"
)

func TestWire_InitializeAPIAndWorker(t *testing.T) {
	cfg := &bootstrap.Config{
		AppEnv:     "local",
		HTTPAddr:   ":8080",
		AIGRPCAddr: "127.0.0.1:50051",
		LogLevel:   "INFO",
	}

	appAPI, err := wire.InitializeAPI(cfg)
	if err != nil {
		t.Fatalf("failed to initialize API: %v", err)
	}
	if appAPI == nil || appAPI.Engine == nil {
		t.Fatal("expected initialized API engine")
	}
	if appAPI.AIClient == nil {
		t.Fatal("expected initialized AIClient when AIGRPCAddr is set")
	}
	t.Cleanup(func() { _ = appAPI.AIClient.Close() })

	// Verify all #854 demo routes are wired (they return 401 without a token, never 404).
	routesToCheck := []struct {
		method string
		path   string
	}{
		{http.MethodPost, "/v1/classify"},
		{http.MethodPost, "/v1/feedback"},
		{http.MethodPost, "/v1/search/interpret"},
		{http.MethodGet, "/v1/catalog/taxonomy"},
		{http.MethodGet, "/v1/catalog/templates"},
		{http.MethodGet, "/v1/catalog/merchant-dictionary"},
		{http.MethodGet, "/admin/v1/stats"},
	}
	for _, rt := range routesToCheck {
		req := httptest.NewRequest(rt.method, rt.path, nil)
		w := httptest.NewRecorder()
		appAPI.Engine.ServeHTTP(w, req)
		if w.Code == http.StatusNotFound {
			t.Errorf("%s %s returned 404 (not wired in wire_gen.go)", rt.method, rt.path)
		}
	}

	appWorker, err := wire.InitializeWorker(cfg)
	if err != nil {
		t.Fatalf("failed to initialize worker: %v", err)
	}
	if appWorker == nil {
		t.Fatal("expected initialized worker")
	}

	// Test sets functions directly
	db, err := wire.ProvideDatabase(cfg)
	if err != nil {
		t.Fatalf("unexpected DB error: %v", err)
	}
	if db != nil {
		t.Errorf("expected nil DB when CoreDatabaseURL is empty, got %v", db)
	}

	checker := wire.ProvideHealthChecker(nil, appAPI.AIClient)
	if checker == nil {
		t.Errorf("expected non-nil checker")
	}
}
