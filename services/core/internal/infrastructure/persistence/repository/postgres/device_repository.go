package postgres

import (
	"context"
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type deviceRepository struct {
	db *gorm.DB
}

func NewDeviceRepository(db *gorm.DB) postgres.DeviceRepository {
	return &deviceRepository{db: db}
}

func (r *deviceRepository) Create(ctx context.Context, device *entities.Device) error {
	m := toDeviceModel(device)
	if m.ID == uuid.Nil {
		m.ID = uuidv7.New().ToGoogleUUID()
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	device.ID = uuidv7.FromGoogleUUID(m.ID)
	device.CreatedAt = m.CreatedAt
	return nil
}

func (r *deviceRepository) GetByID(ctx context.Context, id uuidv7.UUID) (*entities.Device, error) {
	var m DeviceModel
	if err := r.db.WithContext(ctx).Where("id = ?", id.ToGoogleUUID()).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toDeviceDomain(&m), nil
}

func (r *deviceRepository) GetByPublicKey(ctx context.Context, pubKey []byte) (*entities.Device, error) {
	var m DeviceModel
	if err := r.db.WithContext(ctx).Where("public_key = ?", pubKey).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toDeviceDomain(&m), nil
}

func (r *deviceRepository) UpdateLastSeen(ctx context.Context, id uuidv7.UUID) error {
	now := time.Now()
	return r.db.WithContext(ctx).Model(&DeviceModel{}).Where("id = ?", id.ToGoogleUUID()).Update("last_seen_at", now).Error
}

func (r *deviceRepository) Revoke(ctx context.Context, id uuidv7.UUID) error {
	now := time.Now()
	return r.db.WithContext(ctx).Model(&DeviceModel{}).Where("id = ?", id.ToGoogleUUID()).Update("revoked_at", now).Error
}
