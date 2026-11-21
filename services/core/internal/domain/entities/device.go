package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// Device represents a user device registered with core-api.
type Device struct {
	ID         uuidv7.UUID
	UserID     *uuidv7.UUID
	PublicKey  []byte
	Platform   *string
	AppVersion string
	CreatedAt  time.Time
	LastSeenAt *time.Time
	RevokedAt  *time.Time
}

// IsRevoked returns true if the device has been revoked.
func (d *Device) IsRevoked() bool {
	return d.RevokedAt != nil
}
