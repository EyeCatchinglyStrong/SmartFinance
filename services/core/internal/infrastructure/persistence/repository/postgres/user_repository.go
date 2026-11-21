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

type userRepository struct {
	db *gorm.DB
}

func NewUserRepository(db *gorm.DB) postgres.UserRepository {
	return &userRepository{db: db}
}

func (r *userRepository) Create(ctx context.Context, user *entities.User) error {
	m := toUserModel(user)
	if m.ID == uuid.Nil {
		m.ID = uuidv7.New().ToGoogleUUID()
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	user.ID = uuidv7.FromGoogleUUID(m.ID)
	user.CreatedAt = m.CreatedAt
	user.UpdatedAt = m.UpdatedAt
	return nil
}

func (r *userRepository) GetByID(ctx context.Context, id uuidv7.UUID) (*entities.User, error) {
	var m UserModel
	if err := r.db.WithContext(ctx).Where("id = ? AND deleted_at IS NULL", id.ToGoogleUUID()).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toUserDomain(&m), nil
}

func (r *userRepository) GetByPhoneHMAC(ctx context.Context, phoneHMAC []byte) (*entities.User, error) {
	var m UserModel
	if err := r.db.WithContext(ctx).Where("phone_hmac = ? AND deleted_at IS NULL", phoneHMAC).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toUserDomain(&m), nil
}

func (r *userRepository) Update(ctx context.Context, user *entities.User) error {
	m := toUserModel(user)
	m.UpdatedAt = time.Now()
	if err := r.db.WithContext(ctx).Save(m).Error; err != nil {
		return err
	}
	user.UpdatedAt = m.UpdatedAt
	return nil
}

func (r *userRepository) SoftDelete(ctx context.Context, id uuidv7.UUID) error {
	now := time.Now()
	return r.db.WithContext(ctx).Model(&UserModel{}).
		Where("id = ? AND deleted_at IS NULL", id.ToGoogleUUID()).
		Updates(map[string]any{
			"deleted_at": now,
			"updated_at": now,
		}).Error
}
