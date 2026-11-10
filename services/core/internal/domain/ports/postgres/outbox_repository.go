package postgres

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
)

type OutboxRepository interface {
	Create(ctx context.Context, event *entities.OutboxEvent) error
	LockPending(ctx context.Context, limit int) ([]*entities.OutboxEvent, error)
	UpdateStatus(ctx context.Context, eventID string, status enums.OutboxStatus, lastErr *string) error
}
