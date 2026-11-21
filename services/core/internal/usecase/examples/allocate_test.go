package examples_test

import (
	"context"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

func TestAllocateUseCase(t *testing.T) {
	uc := examples.NewAllocateUseCase()
	ctx := context.Background()

	t.Run("Valid split 1000 by 1:1:1 returns 334, 333, 333", func(t *testing.T) {
		req := examples.AllocateRequest{
			Total: examples.MoneyDTO{
				AmountMinor: "1000",
				Currency:    "IRR",
			},
			Ratios: []int64{1, 1, 1},
		}

		res, err := uc.Execute(ctx, req)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}

		if len(res.Parts) != 3 {
			t.Fatalf("expected 3 parts, got %d", len(res.Parts))
		}
		if res.Parts[0].AmountMinor != "334" || res.Parts[0].Currency != "IRR" {
			t.Errorf("expected part 0 to be 334 IRR, got %+v", res.Parts[0])
		}
		if res.Parts[1].AmountMinor != "333" || res.Parts[1].Currency != "IRR" {
			t.Errorf("expected part 1 to be 333 IRR, got %+v", res.Parts[1])
		}
		if res.Parts[2].AmountMinor != "333" || res.Parts[2].Currency != "IRR" {
			t.Errorf("expected part 2 to be 333 IRR, got %+v", res.Parts[2])
		}
	})

	t.Run("Empty ratios returns ValidationError", func(t *testing.T) {
		req := examples.AllocateRequest{
			Total: examples.MoneyDTO{
				AmountMinor: "1000",
				Currency:    "IRR",
			},
			Ratios: []int64{},
		}

		_, err := uc.Execute(ctx, req)
		if err == nil {
			t.Fatalf("expected error, got nil")
		}
		if _, ok := err.(*exceptions.ValidationError); !ok {
			t.Errorf("expected *exceptions.ValidationError, got %T: %v", err, err)
		}
	})

	t.Run("All-zero ratios returns ValidationError", func(t *testing.T) {
		req := examples.AllocateRequest{
			Total: examples.MoneyDTO{
				AmountMinor: "1000",
				Currency:    "IRR",
			},
			Ratios: []int64{0, 0, 0},
		}

		_, err := uc.Execute(ctx, req)
		if err == nil {
			t.Fatalf("expected error, got nil")
		}
		if _, ok := err.(*exceptions.ValidationError); !ok {
			t.Errorf("expected *exceptions.ValidationError, got %T: %v", err, err)
		}
	})

	t.Run("Negative ratio returns ValidationError", func(t *testing.T) {
		req := examples.AllocateRequest{
			Total: examples.MoneyDTO{
				AmountMinor: "1000",
				Currency:    "IRR",
			},
			Ratios: []int64{1, -1, 2},
		}

		_, err := uc.Execute(ctx, req)
		if err == nil {
			t.Fatalf("expected error, got nil")
		}
		if _, ok := err.(*exceptions.ValidationError); !ok {
			t.Errorf("expected *exceptions.ValidationError, got %T: %v", err, err)
		}
	})

	t.Run("Non-IRR/USD currency returns ValidationError", func(t *testing.T) {
		req := examples.AllocateRequest{
			Total: examples.MoneyDTO{
				AmountMinor: "1000",
				Currency:    "EUR",
			},
			Ratios: []int64{1, 1},
		}

		_, err := uc.Execute(ctx, req)
		if err == nil {
			t.Fatalf("expected error, got nil")
		}
		if _, ok := err.(*exceptions.ValidationError); !ok {
			t.Errorf("expected *exceptions.ValidationError, got %T: %v", err, err)
		}
	})
}
