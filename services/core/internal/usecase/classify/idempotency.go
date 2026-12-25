package classify

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// idempotencyLockTTL bounds how long a crashed request can block its key. It is
// well above the longest a request takes.
const idempotencyLockTTL = 30 * time.Second

// reserve claims (subject, key) for one request. It returns the stored record
// when the request already finished, or a lock token when the caller must do the
// work. A key that another request is still working on, or that was used for a
// different request, is a ConflictError.
func reserve(ctx context.Context, idem ports.IdempotencyStore, subject, key, hash string) (*ports.IdempotencyRecord, string, error) {
	rec, token, err := idem.Acquire(ctx, subject, key, idempotencyLockTTL)
	if err != nil {
		return nil, "", fmt.Errorf("claim idempotency key: %w", err)
	}
	if rec != nil {
		if rec.RequestHash != hash {
			return nil, "", exceptions.NewConflictError("Idempotency-Key was already used with a different request")
		}
		return rec, "", nil
	}
	if token == "" {
		return nil, "", exceptions.NewConflictError("a request with this Idempotency-Key is still in progress; retry shortly")
	}
	return nil, token, nil
}

// unlock gives up a claimed key so a retry can run. It runs even when the
// request's context is already cancelled.
func unlock(ctx context.Context, idem ports.IdempotencyStore, subject, key, token string, log *slog.Logger) {
	relCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
	defer cancel()
	if err := idem.Release(relCtx, subject, key, token); err != nil {
		log.Error("could not release idempotency lock", "error", err)
	}
}
