package postgres

import (
	"context"
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type outboxRepository struct {
	db *gorm.DB
}

func NewOutboxRepository(db *gorm.DB) postgres.OutboxRepository {
	return &outboxRepository{db: db}
}

func (r *outboxRepository) Create(ctx context.Context, event *entities.OutboxEvent) error {
	m := &OutboxEventModel{
		ID:          event.ID.ToGoogleUUID(),
		EventID:     event.EventID,
		Topic:       event.Topic,
		RoutingKey:  event.RoutingKey,
		Payload:     event.Payload,
		Status:      string(event.Status),
		RetryCount:  event.RetryCount,
		LastError:   event.LastError,
		CreatedAt:   event.CreatedAt,
		PublishedAt: event.PublishedAt,
	}
	if m.ID == uuid.Nil {
		m.ID = uuidv7.New().ToGoogleUUID()
	}
	if m.Status == "" {
		m.Status = string(enums.OutboxStatusPending)
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	event.ID = uuidv7.FromGoogleUUID(m.ID)
	event.CreatedAt = m.CreatedAt
	return nil
}

func (r *outboxRepository) LockPending(ctx context.Context, limit int) ([]*entities.OutboxEvent, error) {
	var models []OutboxEventModel
	query := r.db.WithContext(ctx).
		Clauses(clause.Locking{Strength: "UPDATE", Options: "SKIP LOCKED"}).
		Where("status = ?", string(enums.OutboxStatusPending)).
		Order("created_at ASC")
	if limit > 0 {
		query = query.Limit(limit)
	}
	if err := query.Find(&models).Error; err != nil {
		return nil, err
	}
	events := make([]*entities.OutboxEvent, len(models))
	for i, m := range models {
		events[i] = &entities.OutboxEvent{
			ID:          uuidv7.FromGoogleUUID(m.ID),
			EventID:     m.EventID,
			Topic:       m.Topic,
			RoutingKey:  m.RoutingKey,
			Payload:     m.Payload,
			Status:      enums.OutboxStatus(m.Status),
			RetryCount:  m.RetryCount,
			LastError:   m.LastError,
			CreatedAt:   m.CreatedAt,
			PublishedAt: m.PublishedAt,
		}
	}
	return events, nil
}

func (r *outboxRepository) UpdateStatus(ctx context.Context, eventID string, status enums.OutboxStatus, lastErr *string) error {
	updates := map[string]any{
		"status":     string(status),
		"last_error": lastErr,
	}
	if status == enums.OutboxStatusPublished {
		now := time.Now()
		updates["published_at"] = &now
	}
	return r.db.WithContext(ctx).Model(&OutboxEventModel{}).Where("event_id = ?", eventID).Updates(updates).Error
}

func (r *outboxRepository) RecordFailure(ctx context.Context, eventID string, errMsg string, maxRetries int) error {
	return r.db.WithContext(ctx).Model(&OutboxEventModel{}).Where("event_id = ?", eventID).Updates(map[string]any{
		"retry_count": gorm.Expr("retry_count + 1"),
		"last_error":  errMsg,
		"status":      gorm.Expr("CASE WHEN retry_count + 1 >= ? THEN ? ELSE status END", maxRetries, string(enums.OutboxStatusFailed)),
	}).Error
}

func (r *outboxRepository) DeletePublishedBefore(ctx context.Context, cutoff time.Time) (int64, error) {
	res := r.db.WithContext(ctx).
		Where("status = ? AND published_at < ?", string(enums.OutboxStatusPublished), cutoff).
		Delete(&OutboxEventModel{})
	return res.RowsAffected, res.Error
}
