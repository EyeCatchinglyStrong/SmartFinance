package postgres

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

type AuditLogRepository interface {
	Append(ctx context.Context, entry *entities.AuditEntry) error
	List(ctx context.Context, limit, offset int) ([]*entities.AuditEntry, error)
}
