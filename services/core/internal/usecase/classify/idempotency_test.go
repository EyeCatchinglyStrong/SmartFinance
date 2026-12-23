package classify

import (
	"context"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
)

func TestReserve_InFlightKeyIsAConflict(t *testing.T) {
	ctx := context.Background()
	idem := newIdem()

	_, token, err := reserve(ctx, idem, "dev", "k", "h")
	if err != nil || token == "" {
		t.Fatalf("first attempt: token %q, err %v", token, err)
	}

	_, _, err = reserve(ctx, idem, "dev", "k", "h")
	var conflict *exceptions.ConflictError
	if !errors.As(err, &conflict) {
		t.Fatalf("concurrent retry: err = %v, want a conflict", err)
	}
}
