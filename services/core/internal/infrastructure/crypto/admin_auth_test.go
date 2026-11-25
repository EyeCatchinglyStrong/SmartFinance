package crypto

import (
	"crypto/rand"
	"encoding/base32"
	"errors"
	"testing"
	"time"
)

func TestAdminArgon2idHashAndVerify(t *testing.T) {
	good := "Correct-Horse-Battery-99!"
	hash, err := HashPassword(good)
	if err != nil {
		t.Fatalf("HashPassword: %v", err)
	}
	if !VerifyPassword(good, hash) {
		t.Fatal("VerifyPassword failed for matching password")
	}
	if VerifyPassword("wrong-password-99!", hash) {
		t.Fatal("VerifyPassword succeeded for wrong password")
	}
}

func TestAdminTOTP_WindowAndReplayRejection(t *testing.T) {
	seed := make([]byte, 20)
	_, _ = rand.Read(seed)
	secretB32 := base32.StdEncoding.WithPadding(base32.NoPadding).EncodeToString(seed)

	now := time.Unix(1700000010, 0).UTC()
	step := now.Unix() / TOTPPeriodSeconds

	codeNow, err := GenerateTOTPAt(seed, now)
	if err != nil {
		t.Fatalf("GenerateTOTPAt: %v", err)
	}
	codePrev, _ := GenerateTOTPAt(seed, now.Add(-30*time.Second))
	codeFarPast, _ := GenerateTOTPAt(seed, now.Add(-90*time.Second))

	usedStep, err := VerifyTOTP(seed, codeNow, 0, now)
	if err != nil || usedStep != step {
		t.Fatalf("VerifyTOTP current failed: step=%d err=%v", usedStep, err)
	}
	if _, err := VerifyTOTP(seed, codeNow, usedStep, now); !errors.Is(err, ErrTOTPReplayed) {
		t.Fatalf("expected ErrTOTPReplayed, got %v", err)
	}
	if _, err := VerifyTOTP(seed, codePrev, step-2, now); err != nil {
		t.Fatalf("expected -1 step to succeed, got %v", err)
	}
	if _, err := VerifyTOTP(seed, codeFarPast, 0, now); !errors.Is(err, ErrInvalidTOTP) {
		t.Fatalf("expected ErrInvalidTOTP for -3 step, got %v", err)
	}
	if BuildTOTPURI("SmartFinance Admin", "admin@example.com", secretB32) == "" {
		t.Fatal("expected non-empty otpauth URI")
	}
}
