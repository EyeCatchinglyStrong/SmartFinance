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

	// Verify all #854 & #856 demo routes are wired and enforce JWT (401 without token, never 404).
	routesToCheck := []struct {
		method string
		path   string
	}{
		{http.MethodGet, "/v1/auth/captcha"},
		{http.MethodPost, "/v1/auth/logout"},
		{http.MethodPost, "/v1/auth/otp/send"},
		{http.MethodPost, "/v1/auth/otp/verify"},
		{http.MethodGet, "/v1/me"},
		{http.MethodPost, "/v1/classify"},
		{http.MethodPost, "/v1/feedback"},
		{http.MethodPost, "/v1/search/interpret"},
		{http.MethodGet, "/v1/catalog/taxonomy"},
		{http.MethodGet, "/v1/catalog/templates"},
		{http.MethodGet, "/v1/catalog/merchant-dictionary"},
		{http.MethodPost, "/v1/catalog/skeletons"},
		{http.MethodPost, "/v1/catalog/parse-stats"},
		{http.MethodPost, "/v1/crypto/balances"},
		{http.MethodGet, "/v1/crypto/prices"},
		{http.MethodGet, "/admin/v1/stats"},
	}
	for _, rt := range routesToCheck {
		req := httptest.NewRequest(rt.method, rt.path, nil)
		w := httptest.NewRecorder()
		appAPI.Engine.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Errorf("%s %s expected 401 without JWT, got %d", rt.method, rt.path, w.Code)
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

	checker := wire.ProvideHealthChecker(nil, appAPI.AIClient, nil)
	if checker == nil {
		t.Errorf("expected non-nil checker")
	}
}

func TestWire_InitializeAPI_FerzOTPProvider(t *testing.T) {
	t.Run("fails when ferz token is missing", func(t *testing.T) {
		cfg := &bootstrap.Config{
			AppEnv:      "local",
			HTTPAddr:    ":8080",
			LogLevel:    "INFO",
			OTPProvider: "ferz",
		}
		if _, err := wire.InitializeAPI(cfg); err == nil {
			t.Fatal("expected error when OTP_PROVIDER=ferz without token")
		}
	})

	t.Run("succeeds when ferz token is configured", func(t *testing.T) {
		cfg := &bootstrap.Config{
			AppEnv:      "local",
			HTTPAddr:    ":8080",
			LogLevel:    "INFO",
			OTPProvider: "ferz",
			FerzBaseURL: "https://gateway.ferzz.ir",
			FerzToken:   "test-token",
		}
		appAPI, err := wire.InitializeAPI(cfg)
		if err != nil {
			t.Fatalf("InitializeAPI with ferz: %v", err)
		}
		if appAPI == nil || appAPI.Engine == nil {
			t.Fatal("expected initialized API engine")
		}
	})

	t.Run("succeeds when redis otp store is configured", func(t *testing.T) {
		cfg := &bootstrap.Config{
			AppEnv:      "local",
			HTTPAddr:    ":8080",
			LogLevel:    "INFO",
			OTPProvider: "ferz",
			FerzBaseURL: "https://gateway.ferzz.ir",
			FerzToken:   "test-token",
			RedisURL:    "redis://127.0.0.1:6379/0",
		}
		appAPI, err := wire.InitializeAPI(cfg)
		if err != nil {
			t.Fatalf("InitializeAPI with redis otp store: %v", err)
		}
		if appAPI == nil || appAPI.Engine == nil {
			t.Fatal("expected initialized API engine")
		}
		if appAPI.Redis == nil {
			t.Fatal("expected shared Redis client to be initialized")
		}
		t.Cleanup(func() { _ = appAPI.Redis.Close() })
	})

	t.Run("fails when redis url is invalid", func(t *testing.T) {
		cfg := &bootstrap.Config{
			AppEnv:      "local",
			HTTPAddr:    ":8080",
			LogLevel:    "INFO",
			OTPProvider: "fake",
			RedisURL:    "://bad-redis-url",
		}
		if _, err := wire.InitializeAPI(cfg); err == nil {
			t.Fatal("expected error for invalid REDIS_URL")
		}
	})
}
