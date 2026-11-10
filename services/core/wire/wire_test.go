package wire_test

import (
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/wire"
)

func TestWire_InitializeAPIAndWorker(t *testing.T) {
	cfg := &bootstrap.Config{
		AppEnv:   "local",
		HTTPAddr: ":8080",
		LogLevel: "INFO",
	}

	appAPI, err := wire.InitializeAPI(cfg)
	if err != nil {
		t.Fatalf("failed to initialize API: %v", err)
	}
	if appAPI == nil || appAPI.Engine == nil {
		t.Fatal("expected initialized API engine")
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

	checker := wire.ProvideHealthChecker(nil)
	if checker == nil {
		t.Errorf("expected non-nil checker")
	}
}
