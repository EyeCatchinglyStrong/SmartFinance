package bootstrap_test

import (
	"os"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

func TestLoadConfig_Defaults(t *testing.T) {
	os.Unsetenv("APP_ENV")
	os.Unsetenv("HTTP_ADDR")
	os.Unsetenv("CORE_DATABASE_URL")
	os.Unsetenv("AI_GRPC_ADDR")
	os.Unsetenv("SENTRY_DSN")
	os.Unsetenv("LOG_LEVEL")

	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		t.Fatalf("unexpected error loading default config: %v", err)
	}

	if cfg.AppEnv != bootstrap.EnvLocal {
		t.Errorf("expected AppEnv %s, got %s", bootstrap.EnvLocal, cfg.AppEnv)
	}
	if cfg.HTTPAddr != bootstrap.DefaultHTTPAddr {
		t.Errorf("expected HTTPAddr %s, got %s", bootstrap.DefaultHTTPAddr, cfg.HTTPAddr)
	}
	if cfg.AIGRPCAddr != bootstrap.DefaultAIGRPCAddr {
		t.Errorf("expected AIGRPCAddr %s, got %s", bootstrap.DefaultAIGRPCAddr, cfg.AIGRPCAddr)
	}
	if cfg.LogLevel != bootstrap.DefaultLogLevel {
		t.Errorf("expected LogLevel %s, got %s", bootstrap.DefaultLogLevel, cfg.LogLevel)
	}

	logger := bootstrap.InitLogger("test-service", cfg)
	if logger == nil {
		t.Fatal("expected logger to not be nil")
	}
}

func TestLoadConfig_ValidationErrors(t *testing.T) {
	os.Setenv("APP_ENV", "invalid_env")
	defer os.Unsetenv("APP_ENV")

	if _, err := bootstrap.LoadConfig(); err == nil {
		t.Errorf("expected error for invalid APP_ENV, got nil")
	}

	os.Setenv("APP_ENV", "production")
	os.Setenv("LOG_LEVEL", "INVALID_LOG_LEVEL")
	defer os.Unsetenv("LOG_LEVEL")

	if _, err := bootstrap.LoadConfig(); err == nil {
		t.Errorf("expected error for invalid LOG_LEVEL, got nil")
	}
}
