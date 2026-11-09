package uuidv7

import (
	"database/sql/driver"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
)

var (
	ErrInvalidUUID   = errors.New("invalid uuid")
	ErrNotVersion7   = errors.New("uuid is not version 7")
	ErrScanNil       = errors.New("cannot scan nil into UUID")
	ErrScanType      = errors.New("unsupported type for UUID scan")
)

// UUID wraps google.uuid.UUID to provide time-ordered UUIDv7 guarantees.
type UUID struct {
	inner uuid.UUID
}

// Nil is the empty zero-value UUID.
var Nil = UUID{inner: uuid.Nil}

// New generates a new cryptographically secure, time-ordered UUIDv7.
func New() UUID {
	u, err := uuid.NewV7()
	if err != nil {
		// Fallback in catastrophic system entropy failure
		panic(fmt.Sprintf("failed to generate uuidv7: %v", err))
	}
	return UUID{inner: u}
}

// Parse parses a string representation of a UUID and validates that it is version 7.
func Parse(s string) (UUID, error) {
	u, err := uuid.Parse(s)
	if err != nil {
		return Nil, ErrInvalidUUID
	}
	if u.Version() != 7 {
		return Nil, ErrNotVersion7
	}
	return UUID{inner: u}, nil
}

// String returns the 36-character hexadecimal representation.
func (u UUID) String() string {
	return u.inner.String()
}

// Time extracts the millisecond timestamp embedded in the UUIDv7 header.
func (u UUID) Time() time.Time {
	sec, nsec := u.inner.Time().UnixTime()
	return time.Unix(sec, nsec)
}

// IsNil returns true if the UUID is zero.
func (u UUID) IsNil() bool {
	return u.inner == uuid.Nil
}

// Value implements the database/sql/driver.Valuer interface.
func (u UUID) Value() (driver.Value, error) {
	if u.IsNil() {
		return nil, nil
	}
	return u.inner.String(), nil
}

// Scan implements the database/sql.Scanner interface.
func (u *UUID) Scan(src any) error {
	if src == nil {
		u.inner = uuid.Nil
		return nil
	}

	switch v := src.(type) {
	case string:
		parsed, err := Parse(v)
		if err != nil {
			return err
		}
		*u = parsed
		return nil
	case []byte:
		parsed, err := Parse(string(v))
		if err != nil {
			return err
		}
		*u = parsed
		return nil
	default:
		return ErrScanType
	}
}

func (u UUID) MarshalText() ([]byte, error) {
	return []byte(u.String()), nil
}

func (u *UUID) UnmarshalText(data []byte) error {
	parsed, err := Parse(string(data))
	if err != nil {
		return err
	}
	*u = parsed
	return nil
}
