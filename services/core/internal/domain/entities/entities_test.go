package entities

import (
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestUser_IsActive(t *testing.T) {
	u := &User{ID: uuidv7.New()}
	if !u.IsActive() {
		t.Errorf("expected user without deleted_at to be active")
	}

	now := time.Now()
	u.DeletedAt = &now
	if u.IsActive() {
		t.Errorf("expected user with deleted_at to be inactive")
	}
}

func TestDevice_IsRevoked(t *testing.T) {
	d := &Device{ID: uuidv7.New()}
	if d.IsRevoked() {
		t.Errorf("expected device without revoked_at to not be revoked")
	}

	now := time.Now()
	d.RevokedAt = &now
	if !d.IsRevoked() {
		t.Errorf("expected device with revoked_at to be revoked")
	}
}
