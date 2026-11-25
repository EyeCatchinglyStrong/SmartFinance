package health_test

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
)

type mockDB struct {
	pingErr error
	delay   time.Duration
}

func (m *mockDB) PingContext(ctx context.Context) error {
	if m.delay > 0 {
		select {
		case <-time.After(m.delay):
		case <-ctx.Done():
			return ctx.Err()
		}
	}
	return m.pingErr
}

type mockAI struct {
	pingErr error
	delay   time.Duration
}

func (m *mockAI) Ping(ctx context.Context) error {
	if m.delay > 0 {
		select {
		case <-time.After(m.delay):
		case <-ctx.Done():
			return ctx.Err()
		}
	}
	return m.pingErr
}

func TestHealthChecks(t *testing.T) {
	ctx := context.Background()

	t.Run("Liveness is always true without IO", func(t *testing.T) {
		checker := health.NewChecker(nil, nil)
		if !checker.CheckLiveness() {
			t.Errorf("expected liveness to be true")
		}
	})

	t.Run("DB up + AI down returns degraded 200", func(t *testing.T) {
		checker := health.NewChecker(&mockDB{pingErr: nil}, &mockAI{pingErr: errors.New("ai offline: 50051")})
		status, checks := checker.CheckReadiness(ctx)

		if status != "degraded" {
			t.Errorf("expected status 'degraded', got %q", status)
		}
		if checks["database"] != "ok" || checks["ai"] != "degraded" {
			t.Errorf("unexpected checks: %+v", checks)
		}
	})

	t.Run("DB down returns not_ready", func(t *testing.T) {
		checker := health.NewChecker(&mockDB{pingErr: errors.New("connection refused 127.0.0.1:5432")}, &mockAI{pingErr: nil})
		status, checks := checker.CheckReadiness(ctx)

		if status != "not_ready" {
			t.Errorf("expected status 'not_ready', got %q", status)
		}
		if checks["database"] != "fail" {
			t.Errorf("unexpected database status: %s", checks["database"])
		}
	})

	t.Run("Check timeout after 1s", func(t *testing.T) {
		checker := health.NewChecker(&mockDB{delay: 2 * time.Second}, nil)
		start := time.Now()
		status, checks := checker.CheckReadiness(ctx)
		elapsed := time.Since(start)

		if elapsed > 1500*time.Millisecond {
			t.Errorf("readiness check took longer than 1.5s: %v", elapsed)
		}
		if status != "not_ready" || checks["database"] != "fail" {
			t.Errorf("expected DB timeout to fail, got %s, %+v", status, checks)
		}
	})
}
