package persistence

import (
	"context"
	"database/sql"
	"errors"
	"math/rand/v2" // nosemgrep: go.lang.security.audit.crypto.math_random.math-random-used
	"time"

	"github.com/jackc/pgx/v5/pgconn"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

const (
	defaultMaxRetries = 3
	defaultBaseDelay  = 15 * time.Millisecond
)

// TxOptions configures isolation level and serialization-retry behavior for RunInTx.
type TxOptions struct {
	Isolation  sql.IsolationLevel
	MaxRetries int
	BaseDelay  time.Duration
}

// RunInTx executes fn inside a transaction at opts.Isolation and retries PostgreSQL
// serialization failures (SQLSTATE 40001) and deadlocks (SQLSTATE 40P01) up to
// MaxRetries times (default 3) with exponential backoff and full jitter.
func RunInTx(ctx context.Context, uow ports.UnitOfWork, opts TxOptions, fn func(ports.RepositoryFactory) error) error {
	maxRetries := opts.MaxRetries
	if maxRetries <= 0 {
		maxRetries = defaultMaxRetries
	}
	baseDelay := opts.BaseDelay
	if baseDelay <= 0 {
		baseDelay = defaultBaseDelay
	}

	scoped := uow
	if opts.Isolation != sql.LevelDefault {
		scoped = uow.WithIsolation(opts.Isolation)
	}

	var lastErr error
	for attempt := 0; attempt <= maxRetries; attempt++ {
		if err := ctx.Err(); err != nil {
			return err
		}
		lastErr = scoped.WithTransaction(fn)
		if lastErr == nil || !isRetryableTxError(lastErr) || attempt == maxRetries {
			return lastErr
		}

		// Exponential backoff with jitter: [0.5*backoff, 1.5*backoff). The jitter
		// only spreads retries out so they do not collide again. It protects
		// nothing, so math/rand is right and crypto/rand would be waste.
		backoff := baseDelay << attempt
		jitter := time.Duration(rand.Int64N(int64(backoff))) //nolint:gosec // non-crypto backoff jitter
		delay := backoff/2 + jitter

		timer := time.NewTimer(delay)
		select {
		case <-ctx.Done():
			timer.Stop()
			return ctx.Err()
		case <-timer.C:
		}
	}
	return lastErr
}

func isRetryableTxError(err error) bool {
	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) {
		return pgErr.Code == "40001" || pgErr.Code == "40P01"
	}
	return false
}
