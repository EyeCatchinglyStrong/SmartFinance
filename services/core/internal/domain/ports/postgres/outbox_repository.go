package postgres

import (
	"context"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
)

type OutboxRepository interface {
	Create(ctx context.Context, event *entities.OutboxEvent) error
	// LockPending returns up to limit pending events oldest first, locked with
	// FOR UPDATE SKIP LOCKED. The lock lasts until the surrounding transaction
	// ends, so call it inside UnitOfWork.WithTransaction.
	LockPending(ctx context.Context, limit int) ([]*entities.OutboxEvent, error)
	UpdateStatus(ctx context.Context, eventID string, status enums.OutboxStatus, lastErr *string) error
	// RecordFailure adds one to retry_count and stores errMsg. When the new
	// retry_count reaches maxRetries the event becomes failed and is no longer
	// picked up; before that it stays pending and is tried again.
	RecordFailure(ctx context.Context, eventID string, errMsg string, maxRetries int) error
	// DeletePublishedBefore removes published events whose published_at is
	// before cutoff and returns how many it removed. Pending and failed events
	// are never removed.
	DeletePublishedBefore(ctx context.Context, cutoff time.Time) (int64, error)
}
