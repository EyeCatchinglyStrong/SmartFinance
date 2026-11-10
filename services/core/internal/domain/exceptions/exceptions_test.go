package exceptions_test

import (
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
)

func TestDomainExceptions(t *testing.T) {
	t.Run("ValidationError", func(t *testing.T) {
		err := exceptions.NewValidationError("invalid input",
			exceptions.InvalidParam{Name: "field1", Reason: "must be positive"},
			exceptions.InvalidParam{Name: "field2", Reason: "required"},
		)
		if !strings.Contains(err.Error(), "field1: must be positive") {
			t.Errorf("expected field1 in error string, got %s", err.Error())
		}
		if len(err.InvalidParams) != 2 {
			t.Errorf("expected 2 invalid params, got %d", len(err.InvalidParams))
		}
	})

	t.Run("NotFoundError", func(t *testing.T) {
		err := exceptions.NewNotFoundError("user", "not found")
		if err.Error() != "user not found: not found" {
			t.Errorf("unexpected error string: %s", err.Error())
		}
	})

	t.Run("ConflictError", func(t *testing.T) {
		err := exceptions.NewConflictError("already exists")
		if err.Error() != "already exists" {
			t.Errorf("unexpected error string: %s", err.Error())
		}
	})

	t.Run("UnauthorizedError", func(t *testing.T) {
		err := exceptions.NewUnauthorizedError("session expired")
		if err.Error() != "session expired" {
			t.Errorf("unexpected error string: %s", err.Error())
		}
	})

	t.Run("ForbiddenError", func(t *testing.T) {
		err := exceptions.NewForbiddenError("admin access required")
		if err.Error() != "admin access required" {
			t.Errorf("unexpected error string: %s", err.Error())
		}
	})
}
