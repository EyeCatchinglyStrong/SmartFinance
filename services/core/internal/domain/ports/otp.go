package ports

import (
	"context"
	"errors"
	"fmt"
	"time"
)

var (
	// ErrOTPExpiredOrBurned indicates the OTP code is missing, expired, or burned after too many failed attempts.
	ErrOTPExpiredOrBurned = errors.New("otp: code expired or burned")
	// ErrOTPResendTooSoon indicates a resend was attempted before the cooldown elapsed.
	ErrOTPResendTooSoon = errors.New("otp: resend requested too soon")
	// ErrOTPDeliveryUnavailable indicates the upstream OTP gateway failed to deliver the code.
	ErrOTPDeliveryUnavailable = errors.New("otp: delivery unavailable")
)

// InvalidOTPError indicates a wrong 5-digit OTP code with remaining attempts.
type InvalidOTPError struct {
	RemainingAttempts int
}

func (e *InvalidOTPError) Error() string {
	return fmt.Sprintf("otp: invalid code (%d attempts remaining)", e.RemainingAttempts)
}

// OTPStore persists pending OTP codes with TTL, resend cooldown, and attempt tracking.
type OTPStore interface {
	Save(ctx context.Context, phone, channel, code string, ttl, resendAfter time.Duration, now time.Time) error
	Verify(ctx context.Context, phone, code string, maxAttempts int, now time.Time) error
	Delete(ctx context.Context, phone string) error
}
