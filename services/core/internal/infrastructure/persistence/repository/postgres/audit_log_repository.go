package postgres

import (
	"context"

	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

type auditLogRepository struct {
	db *gorm.DB
}

func NewAuditLogRepository(db *gorm.DB) postgres.AuditLogRepository {
	return &auditLogRepository{db: db}
}

func (r *auditLogRepository) Append(ctx context.Context, entry *entities.AuditEntry) error {
	m := toAuditLogModel(entry)
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	entry.ID = m.ID
	entry.OccurredAt = m.OccurredAt
	return nil
}

func (r *auditLogRepository) List(ctx context.Context, limit, offset int) ([]*entities.AuditEntry, error) {
	var models []AuditLogModel
	query := r.db.WithContext(ctx).Order("occurred_at DESC")
	if limit > 0 {
		query = query.Limit(limit)
	}
	if offset > 0 {
		query = query.Offset(offset)
	}
	if err := query.Find(&models).Error; err != nil {
		return nil, err
	}
	entries := make([]*entities.AuditEntry, len(models))
	for i := range models {
		entries[i] = toAuditEntryDomain(&models[i])
	}
	return entries, nil
}
