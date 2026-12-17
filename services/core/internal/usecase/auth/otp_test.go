package auth

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
)

type testIssuer struct{ *jwt.Issuer }

func (t testIssuer) NewRefreshToken() (string, error) {
	return jwt.NewOpaqueRefreshToken()
}

func TestOTPService_SendAndVerify_FakeProvider(t *testing.T) {
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("jwt issuer: %v", err)
	}
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true)
	now := time.Date(2026, 12, 4, 12, 0, 0, 0, time.UTC)
	svc.now = func() time.Time { return now }

	ctx := context.Background()
	sendResp, err := svc.Send(ctx, SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "sms",
		Captcha: "eyJhbGdvcml0aG0iOiJTSEEtMjU2In0",
	})
	if err != nil {
		t.Fatalf("send otp: %v", err)
	}
	if sendResp.ExpiresIn != 120 || sendResp.ResendAfter != 60 || sendResp.Channel != "sms" {
		t.Fatalf("unexpected send response: %+v", sendResp)
	}

	// Resend within cooldown must fail
	if _, err := svc.Send(ctx, SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "sms",
		Captcha: "eyJhbGdvcml0aG0iOiJTSEEtMjU2In0",
	}); !errors.Is(err, ErrOTPResendTooSoon) {
		t.Fatalf("expected ErrOTPResendTooSoon, got %v", err)
	}

	// Wrong code returns InvalidOTPError with remaining attempts
	_, err = svc.Verify(ctx, "0193a1b2-0000-7000-8000-000000000001", VerifyOTPRequest{
		Phone: "+989123456789",
		Code:  "00000",
	})
	var invalidErr *InvalidOTPError
	if !errors.As(err, &invalidErr) || invalidErr.RemainingAttempts != 4 {
		t.Fatalf("expected InvalidOTPError(4), got %v", err)
	}

	// Correct fake code succeeds and upgrades to user JWT
	verifyResp, err := svc.Verify(ctx, "0193a1b2-0000-7000-8000-000000000001", VerifyOTPRequest{
		Phone: "+989123456789",
		Code:  "48213",
	})
	if err != nil {
		t.Fatalf("verify otp: %v", err)
	}
	if !verifyResp.IsNewUser || verifyResp.User.MaskedPhone != "0912***6789" || verifyResp.User.Role != "user" {
		t.Fatalf("unexpected verify user: %+v", verifyResp.User)
	}
	claims, err := iss.Verify(verifyResp.Tokens.AccessToken)
	if err != nil {
		t.Fatalf("verify minted jwt: %v", err)
	}
	if claims.IsGuest() || claims.UserID != verifyResp.User.ID {
		t.Fatalf("expected user claims, got %+v", claims)
	}

	// Second login with same phone from another device returns is_new_user=false and linked_devices=2
	now = now.Add(3 * time.Minute)
	if _, err := svc.Send(ctx, SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "bale",
		Captcha: "captcha",
	}); err != nil {
		t.Fatalf("second send: %v", err)
	}
	secondVerify, err := svc.Verify(ctx, "0193a1b2-0000-7000-8000-000000000002", VerifyOTPRequest{
		Phone: "+989123456789",
		Code:  "48213",
	})
	if err != nil {
		t.Fatalf("second verify: %v", err)
	}
	if secondVerify.IsNewUser || secondVerify.User.LinkedDevices != 2 {
		t.Fatalf("expected existing user with 2 devices, got %+v", secondVerify)
	}
}

func TestOTPService_ValidationAndBurnAfterMaxAttempts(t *testing.T) {
	iss, _ := jwt.NewIssuer(jwt.Config{Env: "local"})
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true)
	ctx := context.Background()

	_, err := svc.Send(ctx, SendOTPRequest{Phone: "09123456789", Channel: "sms", Captcha: "x"})
	var valErr *exceptions.ValidationError
	if !errors.As(err, &valErr) {
		t.Fatalf("expected ValidationError for non-E164 phone, got %v", err)
	}

	if _, err := svc.Send(ctx, SendOTPRequest{Phone: "+989123456789", Channel: "sms", Captcha: "x"}); err != nil {
		t.Fatalf("send: %v", err)
	}
	for i := 0; i < 4; i++ {
		_, err := svc.Verify(ctx, "dev-1", VerifyOTPRequest{Phone: "+989123456789", Code: "11111"})
		var inv *InvalidOTPError
		if !errors.As(err, &inv) {
			t.Fatalf("attempt %d: expected InvalidOTPError, got %v", i, err)
		}
	}
	// 5th wrong attempt burns the code
	_, err = svc.Verify(ctx, "dev-1", VerifyOTPRequest{Phone: "+989123456789", Code: "11111"})
	if !errors.Is(err, ErrOTPExpiredOrBurned) {
		t.Fatalf("expected ErrOTPExpiredOrBurned on 5th attempt, got %v", err)
	}
}

type recordingOTPProvider struct {
	sentCode string
	err      error
}

func (p *recordingOTPProvider) Send(_ context.Context, _, _, code string) error {
	if p.err != nil {
		return p.err
	}
	p.sentCode = code
	return nil
}

func TestOTPService_RealProviderGeneratesCodeAndRefundsOnError(t *testing.T) {
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("jwt issuer: %v", err)
	}
	ctx := context.Background()

	t.Run("provider error returns ErrOTPDeliveryUnavailable and refunds cooldown", func(t *testing.T) {
		prov := &recordingOTPProvider{err: errors.New("upstream 503")}
		svc := NewOTPService(prov, testIssuer{iss}, false)

		_, err := svc.Send(ctx, SendOTPRequest{
			Phone:   "+989123456789",
			Channel: "sms",
			Captcha: "captcha",
		})
		if !errors.Is(err, ErrOTPDeliveryUnavailable) {
			t.Fatalf("expected ErrOTPDeliveryUnavailable, got %v", err)
		}

		// Clearing provider error and retrying immediately must NOT hit resend cooldown.
		prov.err = nil
		if _, err := svc.Send(ctx, SendOTPRequest{
			Phone:   "+989123456789",
			Channel: "sms",
			Captcha: "captcha",
		}); err != nil {
			t.Fatalf("expected immediate retry after failed delivery to succeed, got %v", err)
		}
		if !reOTPCode.MatchString(prov.sentCode) {
			t.Fatalf("expected 5-digit code sent to provider, got %q", prov.sentCode)
		}

		// Verifying with the delivered code succeeds.
		resp, err := svc.Verify(ctx, "dev-real-1", VerifyOTPRequest{
			Phone: "+989123456789",
			Code:  prov.sentCode,
		})
		if err != nil {
			t.Fatalf("verify delivered code: %v", err)
		}
		if resp.User.Role != "user" {
			t.Fatalf("expected user role, got %+v", resp.User)
		}
	})
}

type stubOTPRefreshStore struct {
	issuedUserID string
	issuedToken  string
	err          error
}

func (s *stubOTPRefreshStore) Issue(_ context.Context, _, userID, _, rawToken string, _ time.Duration, _ time.Time) error {
	if s.err != nil {
		return s.err
	}
	s.issuedUserID = userID
	s.issuedToken = rawToken
	return nil
}

func TestOTPService_WithRefreshStore(t *testing.T) {
	ctx := context.Background()
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	refStore := &stubOTPRefreshStore{}
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true).WithRefreshStore(refStore)

	if _, err := svc.Send(ctx, SendOTPRequest{Phone: "+989123456789", Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send: %v", err)
	}
	resp, err := svc.Verify(ctx, "dev-1", VerifyOTPRequest{Phone: "+989123456789", Code: "48213"})
	if err != nil {
		t.Fatalf("verify: %v", err)
	}
	if refStore.issuedUserID != resp.User.ID || refStore.issuedToken != resp.Tokens.RefreshToken {
		t.Fatalf("expected refresh token persisted for user %q, got user=%q token=%q", resp.User.ID, refStore.issuedUserID, refStore.issuedToken)
	}

	// Propagates refresh store errors
	refStore.err = errors.New("redis unavailable")
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: "+989129999999", Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send 2: %v", err)
	}
	if _, err := svc.Verify(ctx, "dev-1", VerifyOTPRequest{Phone: "+989129999999", Code: "48213"}); err == nil {
		t.Fatal("expected error when refresh store Issue fails")
	}
}
