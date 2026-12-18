package postgres

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type DeviceRepository interface {
	Create(ctx context.Context, device *entities.Device) error
	GetByID(ctx context.Context, id uuidv7.UUID) (*entities.Device, error)
	GetByPublicKey(ctx context.Context, pubKey []byte) (*entities.Device, error)
	LinkUser(ctx context.Context, deviceID, userID uuidv7.UUID) error
	CountByUserID(ctx context.Context, userID uuidv7.UUID) (int, error)
	UpdateLastSeen(ctx context.Context, id uuidv7.UUID) error
	Revoke(ctx context.Context, id uuidv7.UUID) error
}
