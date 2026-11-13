package postgres

import (
	"context"
	"errors"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// ErrNotFound is wrapped by repository lookups that find no row, so use cases
// can test for it without importing the database library.
var ErrNotFound = errors.New("not found")

type UserRepository interface {
	Create(ctx context.Context, user *entities.User) error
	GetByID(ctx context.Context, id uuidv7.UUID) (*entities.User, error)
	GetByPhoneHMAC(ctx context.Context, phoneHMAC []byte) (*entities.User, error)
	Update(ctx context.Context, user *entities.User) error
	SoftDelete(ctx context.Context, id uuidv7.UUID) error
}
