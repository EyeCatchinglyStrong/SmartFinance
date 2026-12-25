package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"sync"
	"syscall"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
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
	logger.Info("starting core-worker")

	app, err := wire.InitializeWorker(cfg)
	if err != nil {
		logger.Error("failed to initialize worker graph", "error", err)
		os.Exit(1)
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
		relay := outbox.NewRelay(persistence.NewUnitOfWork(app.DB), publisher, relayConfig(app.Metrics), logger)
		relayDone.Add(1)
		go func() {
			defer relayDone.Done()
			if err := relay.Run(relayCtx); err != nil {
				logger.Error("outbox relay stopped", "error", err)
			}
		}()
		logger.Info("outbox relay started")
	}

	// Consumers: results from the AI service come back through these queues.
	redisClient, err := wire.ProvideRedisClient(cfg)
	if err != nil {
		logger.Error("failed to initialize redis", "error", err)
		os.Exit(1)
	}
	if cfg.RabbitMQURL != "" {
		for _, q := range workerConsumers(app.DB, redisClient, logger) {
			relayDone.Add(1)
			go func() {
				defer relayDone.Done()
				runConsumer(relayCtx, cfg.RabbitMQURL, q, logger)
			}()
			logger.Info("consumer registered", "queue", q.queue)
		}
		if redisClient == nil {
			logger.Warn("classify result and dictionary consumers disabled: REDIS_URL is not set")
		}
	}

	// dlq_depth: watch the dead-letter queues. It needs the broker and the
	// registry; without either there is nothing to report to or from.
	var inspector *rabbitmq.AMQPInspector
	if cfg.RabbitMQURL != "" && app.Metrics != nil {
		inspector = rabbitmq.NewAMQPInspector(rabbitmq.URLDialer(cfg.RabbitMQURL))
		depth := rabbitmq.NewDLQDepthReporter(inspector, rabbitmq.DLQQueues(), app.Metrics.SetDLQDepth, rabbitmq.DefaultDepthInterval, logger)
		// Not part of relayDone: it only reads, and a broker that does not
		// answer a dial must not hold up shutdown.
		go func() { _ = depth.Run(relayCtx) }()
		logger.Info("dead-letter queue depth reporting started")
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

	// Stop the relay and consumers first: it drains for up to 10 s so events committed just
	// before shutdown are not left waiting for the next start.
	stopRelay()
	relayDone.Wait()
	if publisher != nil {
		_ = publisher.Close()
	}
	if inspector != nil {
		_ = inspector.Close()
	}

	stopHeartbeat()
	_ = os.Remove(livePath)

	if metricsSrv != nil {
		shutCtx, shutCancel := context.WithTimeout(context.Background(), 5*time.Second)
		_ = metricsSrv.Shutdown(shutCtx)
		shutCancel()
	}

	if app.DB != nil {
		if sqlDB, err := app.DB.DB(); err == nil {
			_ = sqlDB.Close()
		}
	}

	flushSentry()
	logger.Info("core-worker exited cleanly")
}
