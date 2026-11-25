package main

import (
	"errors"
	"fmt"
	"log/slog"
	"os"
	"path/filepath"

	"github.com/golang-migrate/migrate/v4"
	_ "github.com/golang-migrate/migrate/v4/database/postgres"
	_ "github.com/golang-migrate/migrate/v4/source/file"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

func findMigrationsDir() string {
	candidates := []string{
		"migrations",
		"services/core/migrations",
		"../migrations",
		"../../migrations",
	}
	for _, c := range candidates {
		if stat, err := os.Stat(c); err == nil && stat.IsDir() {
			abs, err := filepath.Abs(c)
			if err == nil {
				return abs
			}
			return c
		}
	}
	return "migrations"
}

func main() {
	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		slog.Error("failed to load configuration", "error", err)
		os.Exit(1)
	}

	logger := bootstrap.InitLogger("core-migrate", cfg)

	dbURL := cfg.CoreMigrateDatabaseURL
	if dbURL == "" {
		dbURL = cfg.CoreDatabaseURL
	}
	if dbURL == "" {
		logger.Error("no database URL configured (CORE_MIGRATE_DATABASE_URL or CORE_DATABASE_URL required)")
		os.Exit(1)
	}

	migrationsDir := findMigrationsDir()
	sourceURL := fmt.Sprintf("file://%s", migrationsDir)

	m, err := migrate.New(sourceURL, dbURL)
	if err != nil {
		logger.Error("failed to initialize migration driver", "error", err, "source", sourceURL)
		os.Exit(1)
	}
	defer m.Close()

	command := "up"
	if len(os.Args) > 1 {
		command = os.Args[1]
	}

	switch command {
	case "up":
		if err := m.Up(); err != nil {
			if errors.Is(err, migrate.ErrNoChange) {
				logger.Info("no new migrations to apply")
				return
			}
			logger.Error("migration up failed", "error", err)
			os.Exit(1)
		}
		logger.Info("migrations applied successfully")

	case "down":
		if err := m.Steps(-1); err != nil {
			if errors.Is(err, migrate.ErrNoChange) {
				logger.Info("no change in migrations")
				return
			}
			logger.Error("migration down failed", "error", err)
			os.Exit(1)
		}
		logger.Info("rolled back one migration successfully")

	case "version":
		version, dirty, err := m.Version()
		if err != nil {
			if errors.Is(err, migrate.ErrNilVersion) {
				logger.Info("database version: 0 (no migrations applied)")
				return
			}
			logger.Error("failed to get migration version", "error", err)
			os.Exit(1)
		}
		logger.Info("database migration version", "version", version, "dirty", dirty)

	default:
		logger.Error("unknown command; expected up, down, or version", "command", command)
		os.Exit(1)
	}
}
