package bootstrap

import (
	"log/slog"
	"os"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

// InitLogger initializes structured slog JSON logging according to contracts §2.
func InitLogger(serviceName string, cfg *Config) *slog.Logger {
	var level slog.Level
	switch cfg.LogLevel {
	case "DEBUG":
		level = slog.LevelDebug
	case "WARN":
		level = slog.LevelWarn
	case "ERROR":
		level = slog.LevelError
	default:
		level = slog.LevelInfo
	}

	handler := slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{
		Level:       level,
		ReplaceAttr: crypto.CryptoRedactAttr,
	})

	logger := slog.New(handler).With(
		"service", serviceName,
		"env", cfg.AppEnv,
	)
	slog.SetDefault(logger)

	if cfg.SentryDSN == "" {
		logger.Info("error tracking disabled")
	}

	return logger
}
