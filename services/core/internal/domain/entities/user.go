package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// User represents a registered or guest user in the core service.
type User struct {
	ID         uuidv7.UUID
	PhoneHMAC  []byte
	PhoneEnc   []byte
	Role       enums.UserRole
	DEKWrapped []byte
	KEKID      string
	CreatedAt  time.Time
	UpdatedAt  time.Time
	DeletedAt  *time.Time
}

// IsActive returns true if the user is not soft-deleted.
func (u *User) IsActive() bool {
	return u.DeletedAt == nil
}
