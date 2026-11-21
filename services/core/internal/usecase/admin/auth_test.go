package admin

import (
	"errors"
	"testing"
)

func TestValidatePasswordPolicy(t *testing.T) {
	if err := ValidatePasswordPolicy("123456789012"); !errors.Is(err, ErrWeakPassword) {
		t.Fatalf("expected ErrWeakPassword for breached password, got %v", err)
	}
	if err := ValidatePasswordPolicy("short"); !errors.Is(err, ErrWeakPassword) {
		t.Fatalf("expected ErrWeakPassword for short password, got %v", err)
	}
	if err := ValidatePasswordPolicy("Correct-Horse-Battery-99!"); err != nil {
		t.Fatalf("expected valid password, got %v", err)
	}
}
