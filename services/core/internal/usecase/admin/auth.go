package admin

import (
	"errors"
	"strings"
	"time"
)

const MinPasswordLen = 12

var ErrWeakPassword = errors.New("password does not meet policy or is breached")

var breachedPasswords = map[string]struct{}{
	"123456789012": {},
	"password1234": {},
	"qwerty123456": {},
	"admin1234567": {},
	"letmein12345": {},
	"welcome12345": {},
	"smartfinance": {},
}

// PasswordHasher abstracts Argon2id password hashing and verification.
type PasswordHasher interface {
	Hash(password string) (string, error)
	Verify(password, encoded string) bool
}

// TOTPVerifier abstracts RFC 6238 TOTP validation with replay tracking.
type TOTPVerifier interface {
	Verify(secret []byte, code string, lastUsedStep int64, now time.Time) (int64, error)
}

// ValidatePasswordPolicy enforces >= 12 chars and rejects common breached passwords.
func ValidatePasswordPolicy(password string) error {
	if len(password) < MinPasswordLen {
		return ErrWeakPassword
	}
	if _, bad := breachedPasswords[strings.ToLower(strings.TrimSpace(password))]; bad {
		return ErrWeakPassword
	}
	return nil
}
