package postgres

import (
	"context"

	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

type processedEventRepository struct {
	db *gorm.DB
}

func NewProcessedEventRepository(db *gorm.DB) postgres.ProcessedEventRepository {
	return &processedEventRepository{db: db}
}

func (r *processedEventRepository) Record(ctx context.Context, eventID, consumer string) error {
	m := &ProcessedEventModel{
		EventID:  eventID,
		Consumer: consumer,
	}
	return r.db.WithContext(ctx).Create(m).Error
}

func (r *processedEventRepository) Exists(ctx context.Context, eventID, consumer string) (bool, error) {
	var count int64
	if err := r.db.WithContext(ctx).Model(&ProcessedEventModel{}).
		Where("event_id = ? AND consumer = ?", eventID, consumer).
		Count(&count).Error; err != nil {
		return false, err
	}
	return count > 0, nil
}
