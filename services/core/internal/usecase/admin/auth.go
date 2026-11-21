package admin

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha1"
	"crypto/subtle"
	"encoding/base64"
	"encoding/binary"
	"errors"
	"fmt"
	"net/url"
	"strings"
	"time"

	"golang.org/x/crypto/argon2"
)

const (
	Argon2MemoryKiB   uint32 = 64 * 1024 // 64 MiB
	Argon2Iterations  uint32 = 3
	Argon2Parallelism uint8  = 2
	Argon2KeyLen      uint32 = 32
	MinPasswordLen           = 12
	TOTPPeriodSeconds int64  = 30
)

var (
	ErrWeakPassword = errors.New("password does not meet policy or is breached")
	ErrInvalidTOTP  = errors.New("invalid TOTP code")
	ErrTOTPReplayed = errors.New("TOTP code already used")
)

var breachedPasswords = map[string]struct{}{
	"123456789012": {},
	"password1234": {},
	"qwerty123456": {},
	"admin1234567": {},
	"letmein12345": {},
	"welcome12345": {},
	"smartfinance": {},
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

// HashPassword hashes password using Argon2id (m=64MiB, t=3, p=2) in PHC string format.
func HashPassword(password string) (string, error) {
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return "", err
	}
	dk := argon2.IDKey([]byte(password), salt, Argon2Iterations, Argon2MemoryKiB, Argon2Parallelism, Argon2KeyLen)
	return fmt.Sprintf("$argon2id$v=%d$m=%d,t=%d,p=%d$%s$%s",
		argon2.Version, Argon2MemoryKiB, Argon2Iterations, Argon2Parallelism,
		base64.RawStdEncoding.EncodeToString(salt),
		base64.RawStdEncoding.EncodeToString(dk)), nil
}

// VerifyPassword verifies a plaintext password against a PHC Argon2id hash in constant time.
func VerifyPassword(password, encoded string) bool {
	parts := strings.Split(encoded, "$")
	if len(parts) != 6 || parts[1] != "argon2id" {
		return false
	}
	var m, t uint32
	var p uint8
	if _, err := fmt.Sscanf(parts[3], "m=%d,t=%d,p=%d", &m, &t, &p); err != nil {
		return false
	}
	salt, err := base64.RawStdEncoding.DecodeString(parts[4])
	if err != nil {
		return false
	}
	want, err := base64.RawStdEncoding.DecodeString(parts[5])
	if err != nil || len(want) == 0 {
		return false
	}
	got := argon2.IDKey([]byte(password), salt, t, m, p, uint32(len(want)))
	return subtle.ConstantTimeCompare(got, want) == 1
}

// GenerateTOTPAt computes the 6-digit RFC 6238 HMAC-SHA1 TOTP code at ts.
func GenerateTOTPAt(secret []byte, ts time.Time) (string, error) {
	if len(secret) == 0 {
		return "", errors.New("empty TOTP secret")
	}
	step := uint64(ts.Unix() / TOTPPeriodSeconds)
	var buf [8]byte
	binary.BigEndian.PutUint64(buf[:], step)
	mac := hmac.New(sha1.New, secret)
	mac.Write(buf[:])
	sum := mac.Sum(nil)
	offset := sum[len(sum)-1] & 0x0f
	code := (uint32(sum[offset]&0x7f) << 24) |
		(uint32(sum[offset+1]) << 16) |
		(uint32(sum[offset+2]) << 8) |
		uint32(sum[offset+3])
	return fmt.Sprintf("%06d", code%1000000), nil
}

// VerifyTOTP validates a 6-digit TOTP within ±1 step and rejects replayed steps (<= lastUsedStep).
func VerifyTOTP(secret []byte, code string, lastUsedStep int64, now time.Time) (int64, error) {
	code = strings.TrimSpace(code)
	if len(code) != 6 {
		return 0, ErrInvalidTOTP
	}
	curStep := now.Unix() / TOTPPeriodSeconds
	for delta := int64(-1); delta <= 1; delta++ {
		step := curStep + delta
		cand, err := GenerateTOTPAt(secret, time.Unix(step*TOTPPeriodSeconds, 0).UTC())
		if err != nil {
			return 0, err
		}
		if subtle.ConstantTimeCompare([]byte(cand), []byte(code)) == 1 {
			if step <= lastUsedStep {
				return 0, ErrTOTPReplayed
			}
			return step, nil
		}
	}
	return 0, ErrInvalidTOTP
}

// BuildTOTPURI formats an otpauth:// URI for admin provisioning.
func BuildTOTPURI(issuer, email, secretBase32 string) string {
	label := url.PathEscape(issuer + ":" + email)
	return fmt.Sprintf("otpauth://totp/%s?secret=%s&issuer=%s&algorithm=SHA1&digits=6&period=30",
		label, url.QueryEscape(secretBase32), url.QueryEscape(issuer))
}
