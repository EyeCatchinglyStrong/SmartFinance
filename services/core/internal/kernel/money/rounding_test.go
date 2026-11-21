package money_test

import (
	"testing"

	"pgregory.net/rapid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

func TestRoundingAndTruncation(t *testing.T) {
	t.Run("Bankers rounding", func(t *testing.T) {
		tests := []struct {
			input    float64
			expected int64
		}{
			{1.4, 1},
			{1.5, 2}, // round to even
			{2.5, 2}, // round to even
			{3.5, 4},
			{-1.5, -2},
			{-2.5, -2},
			{0.0, 0},
		}
		for _, tt := range tests {
			res := money.RoundBankers(tt.input)
			if res != tt.expected {
				t.Errorf("RoundBankers(%f): expected %d, got %d", tt.input, tt.expected, res)
			}
		}
	})

	t.Run("Toman truncation towards zero per FR-036", func(t *testing.T) {
		tests := []struct {
			input    int64
			expected int64
		}{
			{0, 0},
			{1, 0},
			{9, 0},
			{10, 10},
			{19, 10},
			{1250005, 1250000},
			{-1, 0},
			{-9, 0},
			{-10, -10},
			{-19, -10},
		}
		for _, tt := range tests {
			res := money.TomanTruncate(tt.input)
			if res != tt.expected {
				t.Errorf("TomanTruncate(%d): expected %d, got %d", tt.input, tt.expected, res)
			}
		}
	})

	t.Run("Allocate largest-remainder distribution", func(t *testing.T) {
		total := money.FromRials(100)
		parts, err := money.Allocate(total, []int{1, 1, 1})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if len(parts) != 3 {
			t.Fatalf("expected 3 parts, got %d", len(parts))
		}
		// 100 split 1:1:1 gives 34, 33, 33
		if parts[0].Amount() != 34 || parts[1].Amount() != 33 || parts[2].Amount() != 33 {
			t.Errorf("expected [34, 33, 33], got [%d, %d, %d]", parts[0].Amount(), parts[1].Amount(), parts[2].Amount())
		}
		var sum int64
		for _, p := range parts {
			sum += p.Amount()
		}
		if sum != total.Amount() {
			t.Errorf("sum %d does not match total %d", sum, total.Amount())
		}
	})
}

func TestAllocatePropertyBased(t *testing.T) {
	rapid.Check(t, func(rt *rapid.T) {
		totalAmount := rapid.Int64Range(0, 10_000_000_000).Draw(rt, "totalAmount")
		numRatios := rapid.IntRange(1, 10).Draw(rt, "numRatios")
		ratios := make([]int, numRatios)
		for i := 0; i < numRatios; i++ {
			ratios[i] = rapid.IntRange(1, 100).Draw(rt, "ratio")
		}

		total := money.FromRials(totalAmount)
		parts, err := money.Allocate(total, ratios)
		if err != nil {
			rt.Fatalf("unexpected allocation error: %v", err)
		}

		var sum int64
		for _, p := range parts {
			sum += p.Amount()
		}
		if sum != totalAmount {
			rt.Fatalf("allocated parts sum %d != total %d", sum, totalAmount)
		}
	})
}
