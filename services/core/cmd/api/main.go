package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/sentry"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/wire"
)

func main() {
	// `api healthcheck` probes the running server and exits; it must not load
	// the full configuration or open the database.
	if len(os.Args) > 1 && os.Args[1] == "healthcheck" {
		os.Exit(runHealthcheckCommand(os.Getenv, os.Stderr))
	}

	// `api catalog validate|publish` are operator commands for the parser
	// template catalog (FR-031, FR-032).
	if len(os.Args) > 1 && os.Args[1] == "catalog" {
		os.Exit(runCatalogCommand(context.Background(), os.Args[2:], os.Getenv, os.Stdout, os.Stderr))
	}

	// `api user ...` are operator commands: they open the database, run once and
	// exit, without starting the server.
	if len(os.Args) > 1 && os.Args[1] == "user" {
		os.Exit(runUserCommand(context.Background(), os.Args[2:], os.Getenv, os.Stdout, os.Stderr))
	}

	// `api admin grant|revoke` provisions or revokes admin portal credentials (018).
	if len(os.Args) > 1 && os.Args[1] == "admin" {
		os.Exit(runAdminCommand(context.Background(), os.Args[2:], os.Getenv, os.Stdout, os.Stderr))
	}

	// `api ping-ai` calls the AI service once to check connectivity and
	// request-id propagation (FR-051).
	if len(os.Args) > 1 && os.Args[1] == "ping-ai" {
		os.Exit(runPingAICommand(context.Background(), os.Args[2:], os.Getenv, os.Stdout, os.Stderr))
	}

	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		slog.Error("failed to load configuration", "error", err)
		os.Exit(1)
	}

	logger := bootstrap.InitLogger("core-api", cfg)

	flushSentry, err := sentry.Init(sentry.Options{DSN: cfg.SentryDSN, Environment: cfg.AppEnv, Service: "core-api"})
	if err != nil {
		logger.Warn("error tracking disabled: sentry init failed", "error", err)
	}
	middleware.SetPanicReporter(sentry.ReportPanic)
	logger.Info("starting core-api", "addr", cfg.HTTPAddr)

	app, err := wire.InitializeAPI(cfg)
	if err != nil {
		logger.Error("failed to initialize API graph", "error", err)
		os.Exit(1)
	}

	srv := &http.Server{
		Addr:              cfg.HTTPAddr,
		Handler:           app.Engine,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	var metricsSrv *http.Server
	if cfg.MetricsAddr != "" && app.Metrics != nil {
		metricsSrv = observability.NewInternalServer(cfg.MetricsAddr, app.Metrics, cfg.PprofEnabled)
		go func() {
			if err := metricsSrv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
				logger.Warn("metrics server stopped", "addr", cfg.MetricsAddr, "error", err)
			}
		}()
	}

	serverErrors := make(chan error, 1)
	go func() {
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			serverErrors <- err
		}
	}()

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	select {
	case err := <-serverErrors:
		logger.Error("server failed to listen and serve", "error", err)
		os.Exit(1)
	case sig := <-quit:
		logger.Info("shutdown signal received", "signal", sig.String())
	}

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	if err := srv.Shutdown(ctx); err != nil {
		logger.Error("graceful shutdown failed", "error", err)
	} else {
		logger.Info("http server gracefully stopped")
	}
	if metricsSrv != nil {
		_ = metricsSrv.Shutdown(ctx)
	}

	if app.AIClient != nil {
		_ = app.AIClient.Close()
	}
	if app.Redis != nil {
		_ = app.Redis.Close()
	}
	if app.DB != nil {
		if sqlDB, err := app.DB.DB(); err == nil {
			_ = sqlDB.Close()
		}
	}

	flushSentry()
	logger.Info("core-api exited cleanly")
}
