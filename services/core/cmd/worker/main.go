package main

import (
	"context"
	"log/slog"
	"os"
	"os/signal"
	"sync"
	"syscall"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/sentry"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/wire"
)

func main() {
	// `worker healthcheck` reads the heartbeat file and exits; it does not
	// start the worker.
	if len(os.Args) > 1 && os.Args[1] == "healthcheck" {
		os.Exit(runHealthcheckCommand(os.Getenv, os.Stderr))
	}

	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		slog.Error("failed to load configuration", "error", err)
		os.Exit(1)
	}

	logger := bootstrap.InitLogger("core-worker", cfg)

	flushSentry, err := sentry.Init(sentry.Options{DSN: cfg.SentryDSN, Environment: cfg.AppEnv, Service: "core-worker"})
	if err != nil {
		logger.Warn("error tracking disabled: sentry init failed", "error", err)
	}
	logger.Info("starting core-worker", "env", cfg.AppEnv)

	app, err := wire.InitializeWorker(cfg)
	if err != nil {
		logger.Error("failed to initialize worker graph", "error", err)
		os.Exit(1)
	}

	logger.Info("no consumers registered")

	// The outbox relay publishes committed events to RabbitMQ. It needs the
	// database and a broker URL; without either the worker still runs, so a
	// developer without a broker is not blocked.
	relayCtx, stopRelay := context.WithCancel(context.Background())
	var relayDone sync.WaitGroup
	var publisher *rabbitmq.Publisher
	switch {
	case cfg.RabbitMQURL == "":
		logger.Info("outbox relay disabled: RABBITMQ_URL is not set")
	case app.DB == nil:
		logger.Warn("outbox relay disabled: no database")
	default:
		publisher = rabbitmq.NewPublisher(cfg.RabbitMQURL)
		relay := outbox.NewRelay(persistence.NewUnitOfWork(app.DB), publisher, outbox.Config{}, logger)
		relayDone.Add(1)
		go func() {
			defer relayDone.Done()
			if err := relay.Run(relayCtx); err != nil {
				logger.Error("outbox relay stopped", "error", err)
			}
		}()
		logger.Info("outbox relay started")
	}

	// Liveness: remove a stale file from an earlier run, then refresh it while
	// the worker is up so `worker healthcheck` can see it.
	livePath := livenessPath(os.Getenv)
	_ = os.Remove(livePath)
	if err := touchLiveness(livePath, time.Now()); err != nil {
		logger.Error("cannot write liveness file; healthcheck will fail", "path", livePath, "error", err)
	}
	heartbeatCtx, stopHeartbeat := context.WithCancel(context.Background())
	go runHeartbeat(heartbeatCtx, livePath, heartbeatInterval, func(err error) {
		logger.Warn("liveness heartbeat failed", "error", err)
	})

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	sig := <-quit
	logger.Info("shutdown signal received", "signal", sig.String())

	// Stop the relay first: it drains for up to 10 s so events committed just
	// before shutdown are not left waiting for the next start.
	stopRelay()
	relayDone.Wait()
	if publisher != nil {
		_ = publisher.Close()
	}

	stopHeartbeat()
	_ = os.Remove(livePath)

	if app.DB != nil {
		if sqlDB, err := app.DB.DB(); err == nil {
			_ = sqlDB.Close()
		}
	}

	flushSentry()
	logger.Info("core-worker exited cleanly")
}
