// Package auth implements OTP send/verify authentication for upgrading an
// anonymous guest device session to an authenticated user session (feature 005).
package auth

import (
	"context"
	"crypto/rand"
	"crypto/subtle"
	"fmt"
	"math/big"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

const (
	otpTTL         = 120 * time.Second
	otpResendAfter = 60 * time.Second
	otpMaxAttempts = 5
	otpRefreshTTL  = 30 * 24 * time.Hour
	fakeOTPCode    = "48213"
)

var (
	reIranPhone = regexp.MustCompile(`^\+989[0-9]{9}$`)
	reOTPCode   = regexp.MustCompile(`^[0-9]{5}$`)

	// ErrOTPExpiredOrBurned indicates the OTP code is missing, expired, or burned after too many failed attempts.
	ErrOTPExpiredOrBurned = ports.ErrOTPExpiredOrBurned
	// ErrOTPResendTooSoon indicates a resend was attempted before the cooldown elapsed.
	ErrOTPResendTooSoon = ports.ErrOTPResendTooSoon
	// ErrOTPDeliveryUnavailable indicates the upstream OTP gateway failed to deliver the code.
	ErrOTPDeliveryUnavailable = ports.ErrOTPDeliveryUnavailable
)

// InvalidOTPError indicates a wrong 5-digit OTP code with remaining attempts.
type InvalidOTPError = ports.InvalidOTPError

// OTPStore persists pending OTP codes with TTL, resend cooldown, and attempt tracking.
type OTPStore = ports.OTPStore

// OTPProvider delivers a 5-digit one-time code to the user's phone or Bale.
type OTPProvider interface {
	Send(ctx context.Context, phone, channel, code string) error
}

// FakeOTPProvider is the deterministic no-op OTP provider for OTP_PROVIDER=fake.
type FakeOTPProvider struct{}

// Send implements OTPProvider without contacting any external SMS/Bale gateway.
func (FakeOTPProvider) Send(_ context.Context, _, _, _ string) error {
	return nil
}

// UserTokenIssuer mints EdDSA access tokens for authenticated users and opaque refresh tokens.
type UserTokenIssuer interface {
	IssueUser(deviceID, userID string) (accessToken string, expiresIn int, err error)
	NewRefreshToken() (string, error)
}

// SendOTPRequest matches openapi SendOtpRequest.
type SendOTPRequest struct {
	Phone   string `json:"phone"`
	Channel string `json:"channel"`
	Captcha string `json:"captcha"`
}

// SendOTPResponse matches openapi SendOtpResponse.
type SendOTPResponse struct {
	ExpiresIn   int    `json:"expires_in"`
	ResendAfter int    `json:"resend_after"`
	Channel     string `json:"channel"`
}

// VerifyOTPRequest matches openapi VerifyOtpRequest.
type VerifyOTPRequest struct {
	Phone string `json:"phone"`
	Code  string `json:"code"`
}

// Me matches openapi Me schema.
type Me struct {
	ID            string `json:"id"`
	MaskedPhone   string `json:"masked_phone"`
	Role          string `json:"role"`
	LinkedDevices int    `json:"linked_devices"`
}

// VerifyOTPResponse matches openapi VerifyOtpResponse.
type VerifyOTPResponse struct {
	User      Me                `json:"user"`
	Tokens    devices.TokenPair `json:"tokens"`
	IsNewUser bool              `json:"is_new_user"`
}

type pendingOTP struct {
	code        string
	channel     string
	expiresAt   time.Time
	resendAfter time.Time
	attempts    int
}

type userRecord struct {
	id      string
	devices map[string]bool
}

// MemoryOTPStore is an in-memory OTPStore used when Redis is not configured.
type MemoryOTPStore struct {
	mu      sync.Mutex
	pending map[string]*pendingOTP
}

// NewMemoryOTPStore constructs an in-memory OTPStore.
func NewMemoryOTPStore() *MemoryOTPStore {
	return &MemoryOTPStore{pending: make(map[string]*pendingOTP)}
}

// Save stores a pending OTP if no active resend cooldown exists for phone.
func (m *MemoryOTPStore) Save(_ context.Context, phone, channel, code string, ttl, resendAfter time.Duration, now time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if existing, ok := m.pending[phone]; ok && now.Before(existing.resendAfter) && now.Before(existing.expiresAt) {
		return ErrOTPResendTooSoon
	}
	m.pending[phone] = &pendingOTP{
		code:        code,
		channel:     channel,
		expiresAt:   now.Add(ttl),
		resendAfter: now.Add(resendAfter),
		attempts:    0,
	}
	return nil
}

// Verify checks code in constant time, tracks attempts, and deletes on success or burn/expiry.
func (m *MemoryOTPStore) Verify(_ context.Context, phone, code string, maxAttempts int, now time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	entry, ok := m.pending[phone]
	if !ok || now.After(entry.expiresAt) {
		delete(m.pending, phone)
		return ErrOTPExpiredOrBurned
	}
	if subtle.ConstantTimeCompare([]byte(code), []byte(entry.code)) != 1 {
		entry.attempts++
		remaining := maxAttempts - entry.attempts
		if remaining <= 0 {
			delete(m.pending, phone)
			return ErrOTPExpiredOrBurned
		}
		return &InvalidOTPError{RemainingAttempts: remaining}
	}
	delete(m.pending, phone)
	return nil
}

// Delete removes any pending OTP for phone (used to refund cooldown on delivery error).
func (m *MemoryOTPStore) Delete(_ context.Context, phone string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.pending, phone)
	return nil
}

// RefreshTokenPersister stores newly minted user refresh tokens so
// POST /v1/auth/token/refresh can rotate them with user claims intact.
type RefreshTokenPersister interface {
	Issue(ctx context.Context, deviceID, userID, familyID, rawToken string, ttl time.Duration, now time.Time) error
}

// OTPService handles /v1/auth/otp/send and /v1/auth/otp/verify.
type OTPService struct {
	provider     OTPProvider
	issuer       UserTokenIssuer
	store        OTPStore
	refreshStore RefreshTokenPersister
	useFake      bool
	now          func() time.Time

	mu    sync.Mutex
	users map[string]*userRecord
}

// NewOTPService creates an OTPService configured with the given provider and token issuer.
func NewOTPService(provider OTPProvider, issuer UserTokenIssuer, useFake bool) *OTPService {
	if provider == nil {
		provider = FakeOTPProvider{}
	}
	return &OTPService{
		provider: provider,
		issuer:   issuer,
		store:    NewMemoryOTPStore(),
		useFake:  useFake,
		now:      time.Now,
		users:    make(map[string]*userRecord),
	}
}

// WithStore replaces the default in-memory OTPStore (e.g., with Redis).
func (s *OTPService) WithStore(store OTPStore) *OTPService {
	if store != nil {
		s.store = store
	}
	return s
}

// WithRefreshStore persists newly issued user refresh tokens in the shared
// refresh-token store (e.g. Redis) so user sessions can be refreshed.
func (s *OTPService) WithRefreshStore(store RefreshTokenPersister) *OTPService {
	if store != nil {
		s.refreshStore = store
	}
	return s
}

// Send validates the request, enforces resend cooldown, and dispatches the 5-digit OTP.
func (s *OTPService) Send(ctx context.Context, req SendOTPRequest) (*SendOTPResponse, error) {
	if err := validateSendOTP(req); err != nil {
		return nil, err
	}

	now := s.now().UTC()
	code := fakeOTPCode
	if !s.useFake {
		var err error
		code, err = generateOTPCode()
		if err != nil {
			return nil, fmt.Errorf("otp: generate code: %w", err)
		}
	}

	if err := s.store.Save(ctx, req.Phone, req.Channel, code, otpTTL, otpResendAfter, now); err != nil {
		return nil, err
	}

	if err := s.provider.Send(ctx, req.Phone, req.Channel, code); err != nil {
		_ = s.store.Delete(ctx, req.Phone)
		return nil, fmt.Errorf("otp: send via provider: %w: %w", ErrOTPDeliveryUnavailable, err)
	}

	return &SendOTPResponse{
		ExpiresIn:   int(otpTTL.Seconds()),
		ResendAfter: int(otpResendAfter.Seconds()),
		Channel:     req.Channel,
	}, nil
}

// Verify checks the 5-digit code, creates or finds the user, links the device, and issues a user TokenPair.
func (s *OTPService) Verify(ctx context.Context, deviceID string, req VerifyOTPRequest) (*VerifyOTPResponse, error) {
	if strings.TrimSpace(deviceID) == "" {
		return nil, exceptions.NewUnauthorizedError("device_id required")
	}
	if err := validateVerifyOTP(req); err != nil {
		return nil, err
	}

	now := s.now().UTC()
	if err := s.store.Verify(ctx, req.Phone, req.Code, otpMaxAttempts, now); err != nil {
		return nil, err
	}

	s.mu.Lock()
	usr, exists := s.users[req.Phone]
	isNew := !exists
	if !exists {
		usr = &userRecord{
			id:      uuidv7.New().String(),
			devices: make(map[string]bool),
		}
		s.users[req.Phone] = usr
	}
	usr.devices[deviceID] = true
	userID := usr.id
	linkedDevices := len(usr.devices)
	s.mu.Unlock()

	accessToken, expiresIn, err := s.issuer.IssueUser(deviceID, userID)
	if err != nil {
		return nil, fmt.Errorf("otp: issue user access token: %w", err)
	}
	refreshToken, err := s.issuer.NewRefreshToken()
	if err != nil {
		return nil, fmt.Errorf("otp: issue refresh token: %w", err)
	}
	if s.refreshStore != nil {
		if err := s.refreshStore.Issue(ctx, deviceID, userID, uuidv7.New().String(), refreshToken, otpRefreshTTL, now); err != nil {
			return nil, fmt.Errorf("otp: persist refresh token: %w", err)
		}
	}

	return &VerifyOTPResponse{
		User: Me{
			ID:            userID,
			MaskedPhone:   maskIranianPhone(req.Phone),
			Role:          "user",
			LinkedDevices: linkedDevices,
		},
		Tokens: devices.TokenPair{
			AccessToken:  accessToken,
			TokenType:    "Bearer",
			ExpiresIn:    expiresIn,
			RefreshToken: refreshToken,
		},
		IsNewUser: isNew,
	}, nil
}

func validateSendOTP(req SendOTPRequest) error {
	var bad []exceptions.InvalidParam
	if !reIranPhone.MatchString(req.Phone) {
		bad = append(bad, exceptions.InvalidParam{Name: "phone", Reason: "must match E.164 Iranian mobile ^\\+989[0-9]{9}$"})
	}
	if req.Channel != "sms" && req.Channel != "bale" {
		bad = append(bad, exceptions.InvalidParam{Name: "channel", Reason: "must be sms or bale"})
	}
	if strings.TrimSpace(req.Captcha) == "" || len(req.Captcha) > 2048 {
		bad = append(bad, exceptions.InvalidParam{Name: "captcha", Reason: "required, max 2048 chars"})
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid send otp request", bad...)
	}
	return nil
}

func validateVerifyOTP(req VerifyOTPRequest) error {
	var bad []exceptions.InvalidParam
	if !reIranPhone.MatchString(req.Phone) {
		bad = append(bad, exceptions.InvalidParam{Name: "phone", Reason: "must match E.164 Iranian mobile ^\\+989[0-9]{9}$"})
	}
	if !reOTPCode.MatchString(req.Code) {
		bad = append(bad, exceptions.InvalidParam{Name: "code", Reason: "must be 5 digits"})
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid verify otp request", bad...)
	}
	return nil
}

func generateOTPCode() (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(100000))
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%05d", n.Int64()), nil
}

func maskIranianPhone(e164 string) string {
	// +989123456789 -> 0912***6789
	if len(e164) != 13 || !strings.HasPrefix(e164, "+989") {
		return "***"
	}
	local := "0" + e164[3:]
	return local[:4] + "***" + local[7:]
}
