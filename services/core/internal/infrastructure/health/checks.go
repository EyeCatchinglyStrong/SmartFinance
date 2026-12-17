package health

import (
	"context"
	"time"
)

// DBPinger pings the core database.
type DBPinger interface {
	PingContext(ctx context.Context) error
}

// AIPinger pings the AI service.
type AIPinger interface {
	Ping(ctx context.Context) error
}

// RedisPinger pings the shared Redis instance.
type RedisPinger interface {
	Ping(ctx context.Context) error
}

// Checker performs liveness and readiness health checks.
type Checker struct {
	db    DBPinger
	ai    AIPinger
	redis RedisPinger
}

// NewChecker creates a new Checker instance.
func NewChecker(db DBPinger, ai AIPinger, redis RedisPinger) *Checker {
	return &Checker{db: db, ai: ai, redis: redis}
}

// CheckLiveness performs quick liveness check without I/O.
func (c *Checker) CheckLiveness() bool {
	return true
}

// CheckReadiness performs readiness checks with a 1s timeout per check.
// Does not leak host, port, or error text per FR-052.
func (c *Checker) CheckReadiness(parentCtx context.Context) (status string, checks map[string]string) {
	checks = make(map[string]string)
	dbOK := true

	// 1. Database check (critical: if down -> not_ready 503)
	if c.db != nil {
		ctx, cancel := context.WithTimeout(parentCtx, 1*time.Second)
		defer cancel()

		if err := c.db.PingContext(ctx); err != nil {
			checks["database"] = "fail"
			dbOK = false
		} else {
			checks["database"] = "ok"
		}
	} else {
		checks["database"] = "ok"
	}

	// 2. Redis check (required: if down -> not_ready 503)
	redisOK := true
	if c.redis != nil {
		ctx, cancel := context.WithTimeout(parentCtx, 1*time.Second)
		defer cancel()

		if err := c.redis.Ping(ctx); err != nil {
			checks["redis"] = "fail"
			redisOK = false
		} else {
			checks["redis"] = "ok"
		}
	} else {
		checks["redis"] = "ok"
	}

	// 3. AI check (optional: if down -> degraded 200)
	if c.ai != nil {
		ctx, cancel := context.WithTimeout(parentCtx, 1*time.Second)
		defer cancel()

		if err := c.ai.Ping(ctx); err != nil {
			checks["ai"] = "degraded"
		} else {
			checks["ai"] = "ok"
		}
	} else {
		checks["ai"] = "degraded"
	}

	if !dbOK || !redisOK {
		return "not_ready", checks
	}

	if checks["ai"] == "degraded" {
		return "degraded", checks
	}

	return "ok", checks
}
