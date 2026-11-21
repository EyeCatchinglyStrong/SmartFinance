package money_test

import (
	"encoding/json"
	"errors"
	"math"
	"testing"

	"pgregory.net/rapid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

func TestAllocate_LargeAndBoundaryRegression(t *testing.T) {
	t.Run("large rials and large ratios do not panic or overflow", func(t *testing.T) {
		total := money.FromRials(1_000_000_000_000)
		parts, err := money.Allocate(total, []int64{500_000_000, 500_000_000})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if len(parts) != 2 {
			t.Fatalf("expected 2 parts, got %d", len(parts))
		}
		if parts[0].Amount() != 500_000_000_000 || parts[1].Amount() != 500_000_000_000 {
			t.Fatalf("unexpected parts: %+v", parts)
		}
	})

	t.Run("math.MinInt64 equal split", func(t *testing.T) {
		total := money.FromRials(math.MinInt64)
		parts, err := money.Allocate(total, []int64{1, 1})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		// math.MinInt64 = -9223372036854775808, split 1:1 -> -4611686018427387904 each
		const half = math.MinInt64 / 2
		if parts[0].Amount() != half || parts[1].Amount() != half {
			t.Fatalf("expected [%d, %d], got [%d, %d]", half, half, parts[0].Amount(), parts[1].Amount())
		}
	})

	t.Run("math.MinInt64 single ratio", func(t *testing.T) {
		total := money.FromRials(math.MinInt64)
		parts, err := money.Allocate(total, []int64{1})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if parts[0].Amount() != math.MinInt64 {
			t.Fatalf("expected %d, got %d", int64(math.MinInt64), parts[0].Amount())
		}
	})

	t.Run("math.MaxInt64 with large unequal ratios", func(t *testing.T) {
		total := money.FromRials(math.MaxInt64)
		parts, err := money.Allocate(total, []int64{math.MaxInt64, math.MaxInt64, 1})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		var sum int64
		for _, p := range parts {
			sum += p.Amount()
		}
		if sum != math.MaxInt64 {
			t.Fatalf("sum %d != MaxInt64 %d", sum, int64(math.MaxInt64))
		}
	})
}

func TestAllocate_FullRangeProperty(t *testing.T) {
	rapid.Check(t, func(rt *rapid.T) {
		totalAmount := rapid.Int64().Draw(rt, "totalAmount")
		numRatios := rapid.IntRange(1, 8).Draw(rt, "numRatios")
		ratios := make([]int64, numRatios)
		var hasPositive bool
		for i := 0; i < numRatios; i++ {
			ratios[i] = rapid.Int64Range(0, math.MaxInt64).Draw(rt, "ratio")
			if ratios[i] > 0 {
				hasPositive = true
			}
		}
		if !hasPositive {
			ratios[0] = 1
		}

		curr := money.CurrencyIRR
		if rapid.Bool().Draw(rt, "isUSD") {
			curr = money.CurrencyUSD
		}
		total, err := money.FromMinor(totalAmount, curr)
		if err != nil {
			rt.Fatalf("FromMinor failed: %v", err)
		}

		parts, err := money.Allocate(total, ratios)
		if err != nil {
			rt.Fatalf("Allocate failed for total=%d ratios=%v: %v", totalAmount, ratios, err)
		}
		if len(parts) != numRatios {
			rt.Fatalf("len(parts)=%d != %d", len(parts), numRatios)
		}

		// Conservation: sum of parts == total (using Money.Add to avoid test overflow)
		acc, _ := money.FromMinor(0, curr)
		for i, p := range parts {
			if p.Currency() != curr {
				rt.Fatalf("part %d currency %q != %q", i, p.Currency(), curr)
			}
			if totalAmount >= 0 && p.Amount() < 0 {
				rt.Fatalf("part %d negative (%d) for non-negative total %d", i, p.Amount(), totalAmount)
			}
			if totalAmount < 0 && p.Amount() > 0 {
				rt.Fatalf("part %d positive (%d) for negative total %d", i, p.Amount(), totalAmount)
			}
			acc, err = acc.Add(p)
			if err != nil {
				rt.Fatalf("summing parts overflowed: %v", err)
			}
		}
		if acc.Amount() != totalAmount {
			rt.Fatalf("sum %d != total %d", acc.Amount(), totalAmount)
		}
	})
}

func TestMulInt_MinInt64Overflow(t *testing.T) {
	m := money.FromRials(math.MinInt64)
	if _, err := m.MulInt(-1); !errors.Is(err, money.ErrOverflow) {
		t.Fatalf("MinInt64 * -1: expected ErrOverflow, got %v", err)
	}

	mNegOne := money.FromRials(-1)
	if _, err := mNegOne.MulInt(math.MinInt64); !errors.Is(err, money.ErrOverflow) {
		t.Fatalf("-1 * MinInt64: expected ErrOverflow, got %v", err)
	}

	// MinInt64 * 1 is valid and must succeed.
	res, err := m.MulInt(1)
	if err != nil || res.Amount() != math.MinInt64 {
		t.Fatalf("MinInt64 * 1: expected (%d, nil), got (%d, %v)", int64(math.MinInt64), res.Amount(), err)
	}
}

func TestParseMinor_And_FromMinor(t *testing.T) {
	tests := []struct {
		name    string
		input   string
		want    int64
		wantErr error
	}{
		{name: "ascii digits", input: "1250000", want: 1250000},
		{name: "persian digits", input: "۱۲۵۰۰۰۰", want: 1250000},
		{name: "ascii comma grouping", input: "1,250,000", want: 1250000},
		{name: "persian separator grouping", input: "۱٬۲۵۰٬۰۰۰", want: 1250000},
		{name: "negative ascii", input: "-50000", want: -50000},
		{name: "negative persian", input: "-۵۰٬۰۰۰", want: -50000},
		{name: "zero", input: "0", want: 0},
		{name: "decimal rejected", input: "10.5", wantErr: money.ErrInvalidAmount},
		{name: "exponent rejected", input: "1e6", wantErr: money.ErrInvalidAmount},
		{name: "leading space rejected", input: " 12", wantErr: money.ErrInvalidAmount},
		{name: "trailing space rejected", input: "12 ", wantErr: money.ErrInvalidAmount},
		{name: "inner space rejected", input: "12 34", wantErr: money.ErrInvalidAmount},
		{name: "empty rejected", input: "", wantErr: money.ErrInvalidAmount},
		{name: "dash only rejected", input: "-", wantErr: money.ErrInvalidAmount},
		{name: "plus rejected", input: "+100", wantErr: money.ErrInvalidAmount},
		{name: "leading separator rejected", input: ",100", wantErr: money.ErrInvalidAmount},
		{name: "trailing separator rejected", input: "100,", wantErr: money.ErrInvalidAmount},
		{name: "double separator rejected", input: "1,,000", wantErr: money.ErrInvalidAmount},
		{name: "20 digits rejected", input: "12345678901234567890", wantErr: money.ErrInvalidAmount},
		{name: "19 digits overflow", input: "9999999999999999999", wantErr: money.ErrOverflow},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := money.ParseMinor(tt.input)
			if tt.wantErr != nil {
				if !errors.Is(err, tt.wantErr) {
					t.Fatalf("ParseMinor(%q): expected error %v, got %v (val=%d)", tt.input, tt.wantErr, err, got)
				}
				return
			}
			if err != nil {
				t.Fatalf("ParseMinor(%q): unexpected error: %v", tt.input, err)
			}
			if got != tt.want {
				t.Fatalf("ParseMinor(%q): got %d, want %d", tt.input, got, tt.want)
			}
		})
	}

	t.Run("FromMinor validation", func(t *testing.T) {
		m, err := money.FromMinor(500, money.CurrencyUSD)
		if err != nil || m.Amount() != 500 || m.Currency() != money.CurrencyUSD {
			t.Fatalf("unexpected FromMinor result: (%+v, %v)", m, err)
		}
		if _, err := money.FromMinor(500, money.Currency("EUR")); !errors.Is(err, money.ErrInvalidCurrency) {
			t.Fatalf("expected ErrInvalidCurrency, got %v", err)
		}
	})
}

func TestMoneyJSONRoundTrip_Property(t *testing.T) {
	rapid.Check(t, func(rt *rapid.T) {
		amount := rapid.Int64().Draw(rt, "amount")
		curr := money.CurrencyIRR
		if rapid.Bool().Draw(rt, "isUSD") {
			curr = money.CurrencyUSD
		}
		orig, err := money.FromMinor(amount, curr)
		if err != nil {
			rt.Fatalf("FromMinor failed: %v", err)
		}

		data, err := json.Marshal(orig)
		if err != nil {
			rt.Fatalf("Marshal failed: %v", err)
		}

		var decoded money.Money
		if err := json.Unmarshal(data, &decoded); err != nil {
			rt.Fatalf("Unmarshal(%s) failed: %v", string(data), err)
		}
		if decoded.Amount() != orig.Amount() || decoded.Currency() != orig.Currency() {
			rt.Fatalf("round-trip mismatch: got %+v, want %+v (json=%s)", decoded, orig, string(data))
		}
	})
}
