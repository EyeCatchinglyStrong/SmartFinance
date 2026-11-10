package main

import (
	"log/slog"
	"os"
	"os/signal"
	"syscall"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/wire"
)

func main() {
	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		slog.Error("failed to load configuration", "error", err)
		os.Exit(1)
	}

	logger := bootstrap.InitLogger("core-worker", cfg)
	logger.Info("starting core-worker", "env", cfg.AppEnv)

	app, err := wire.InitializeWorker(cfg)
	if err != nil {
		logger.Error("failed to initialize worker graph", "error", err)
		os.Exit(1)
	}

	logger.Info("no consumers registered")

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	sig := <-quit
	logger.Info("shutdown signal received", "signal", sig.String())

	if app.DB != nil {
		if sqlDB, err := app.DB.DB(); err == nil {
			_ = sqlDB.Close()
		}
	}

	logger.Info("core-worker exited cleanly")
}
