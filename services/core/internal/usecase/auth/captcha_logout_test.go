package auth

import (
	"context"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
)

func TestOTPService_CreateCaptcha_GetMe_Logout(t *testing.T) {
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true)

	ch, err := svc.CreateCaptcha()
	if err != nil {
		t.Fatalf("create captcha: %v", err)
	}
	if ch.Algorithm != "SHA-256" || ch.Challenge == "" || ch.Salt == "" || ch.Signature == "" || ch.MaxNumber != 100000 {
		t.Fatalf("unexpected captcha challenge: %+v", ch)
	}

	// Guest (empty userID) -> ForbiddenError
	if _, err := svc.GetMe(""); err == nil {
		t.Fatal("expected error for empty userID")
	} else {
		var forb *exceptions.ForbiddenError
		if !errors.As(err, &forb) {
			t.Fatalf("expected ForbiddenError, got %v", err)
		}
	}

	ctx := context.Background()
	if _, err := svc.Send(ctx, SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "sms",
		Captcha: "ok",
	}); err != nil {
		t.Fatalf("send: %v", err)
	}
	verifyResp, err := svc.Verify(ctx, "dev-1", VerifyOTPRequest{
		Phone: "+989123456789",
		Code:  "48213",
	})
	if err != nil {
		t.Fatalf("verify: %v", err)
	}

	me, err := svc.GetMe(verifyResp.User.ID)
	if err != nil {
		t.Fatalf("get me: %v", err)
	}
	if me.MaskedPhone != "0912***6789" || me.LinkedDevices != 1 {
		t.Fatalf("unexpected me: %+v", me)
	}

	if err := svc.Logout("dev-1"); err != nil {
		t.Fatalf("logout: %v", err)
	}
	meAfter, err := svc.GetMe(verifyResp.User.ID)
	if err != nil {
		t.Fatalf("get me after logout: %v", err)
	}
	if meAfter.LinkedDevices != 0 {
		t.Fatalf("expected 0 linked devices after logout, got %d", meAfter.LinkedDevices)
	}
}
