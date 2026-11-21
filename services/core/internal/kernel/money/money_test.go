package money_test

import (
	"encoding/json"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"pgregory.net/rapid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

type vectorCase struct {
	Rials          string `json:"rials"`
	TomanDisplayFa string `json:"toman_display_fa"`
	RialDisplayFa  string `json:"rial_display_fa"`
}

func loadFormatVectors(t *testing.T) []vectorCase {
	t.Helper()
	// Try relative paths from current test file to repo root
	paths := []string{
		filepath.Join("..", "..", "..", "..", "..", "testdata", "money-format-vectors.json"),
		filepath.Join("..", "..", "..", "testdata", "money-format-vectors.json"),
		filepath.Join("testdata", "money-format-vectors.json"),
	}
	var data []byte
	var err error
	for _, p := range paths {
		data, err = os.ReadFile(p)
		if err == nil {
			break
		}
	}
	if err != nil {
		t.Fatalf("could not load money-format-vectors.json: %v", err)
	}
	var vectors []vectorCase
	if err := json.Unmarshal(data, &vectors); err != nil {
		t.Fatalf("could not parse money-format-vectors.json: %v", err)
	}
	return vectors
}

func TestMoneyConstructors(t *testing.T) {
	t.Run("FromRials creates valid IRR money", func(t *testing.T) {
		m := money.FromRials(1000)
		if m.Amount() != 1000 {
			t.Errorf("expected 1000, got %d", m.Amount())
		}
		if m.Currency() != money.CurrencyIRR {
			t.Errorf("expected IRR, got %s", m.Currency())
		}
	})

	t.Run("FromTomans multiplies by 10", func(t *testing.T) {
		m, err := money.FromTomans(100)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if m.Amount() != 1000 {
			t.Errorf("expected 1000 rials, got %d", m.Amount())
		}
	})

	t.Run("FromTomans detects overflow", func(t *testing.T) {
		_, err := money.FromTomans(math.MaxInt64 / 5)
		if err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow, got %v", err)
		}
	})

	t.Run("New rejects non-allowlisted currency", func(t *testing.T) {
		_, err := money.New(100, money.Currency("EUR"))
		if err != money.ErrInvalidCurrency {
			t.Errorf("expected ErrInvalidCurrency, got %v", err)
		}
	})
}

func TestMoneyArithmetic(t *testing.T) {
	m1 := money.FromRials(500)
	m2 := money.FromRials(300)

	t.Run("Add success", func(t *testing.T) {
		res, err := m1.Add(m2)
		if err != nil || res.Amount() != 800 {
			t.Errorf("expected 800, got %v, err: %v", res.Amount(), err)
		}
	})

	t.Run("Sub success", func(t *testing.T) {
		res, err := m1.Sub(m2)
		if err != nil || res.Amount() != 200 {
			t.Errorf("expected 200, got %v, err: %v", res.Amount(), err)
		}
	})

	t.Run("Add overflow", func(t *testing.T) {
		maxM := money.FromRials(math.MaxInt64)
		_, err := maxM.Add(money.FromRials(1))
		if err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow, got %v", err)
		}
	})

	t.Run("Sub overflow", func(t *testing.T) {
		minM := money.FromRials(math.MinInt64)
		_, err := minM.Sub(money.FromRials(1))
		if err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow, got %v", err)
		}
	})

	t.Run("Neg success and overflow", func(t *testing.T) {
		neg, err := m1.Neg()
		if err != nil || neg.Amount() != -500 {
			t.Errorf("expected -500, got %v, err: %v", neg.Amount(), err)
		}
		_, err = money.FromRials(math.MinInt64).Neg()
		if err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow for Neg(MinInt64), got %v", err)
		}
	})

	t.Run("Currency mismatch and additional overflow cases", func(t *testing.T) {
		mUSD, _ := money.New(100, money.Currency("USD"))
		mIRR := money.FromRials(100)

		if _, err := mIRR.Add(mUSD); err != money.ErrCurrencyMismatch {
			t.Errorf("expected ErrCurrencyMismatch, got %v", err)
		}
		if _, err := mIRR.Sub(mUSD); err != money.ErrCurrencyMismatch {
			t.Errorf("expected ErrCurrencyMismatch, got %v", err)
		}
		if _, err := mIRR.Cmp(mUSD); err != money.ErrCurrencyMismatch {
			t.Errorf("expected ErrCurrencyMismatch, got %v", err)
		}

		// Negative add overflow
		minM := money.FromRials(math.MinInt64)
		if _, err := minM.Add(money.FromRials(-1)); err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow, got %v", err)
		}

		// Positive sub overflow (subtracting negative)
		maxM := money.FromRials(math.MaxInt64)
		if _, err := maxM.Sub(money.FromRials(-1)); err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow, got %v", err)
		}
	})

	t.Run("MulInt and Cmp and predicates", func(t *testing.T) {
		m := money.FromRials(100)

		// Predicates
		if m.IsZero() || !m.IsPositive() || m.IsNegative() {
			t.Errorf("invalid predicates for positive money")
		}
		zero := money.FromRials(0)
		if !zero.IsZero() || zero.IsPositive() || zero.IsNegative() {
			t.Errorf("invalid predicates for zero money")
		}
		neg := money.FromRials(-100)
		if neg.IsZero() || neg.IsPositive() || !neg.IsNegative() {
			t.Errorf("invalid predicates for negative money")
		}

		// MulInt
		zeroMul, err := m.MulInt(0)
		if err != nil || zeroMul.Amount() != 0 {
			t.Errorf("expected 0, got %v, err: %v", zeroMul, err)
		}
		fromZeroMul, err := zero.MulInt(10)
		if err != nil || fromZeroMul.Amount() != 0 {
			t.Errorf("expected 0, got %v, err: %v", fromZeroMul, err)
		}
		prod, err := m.MulInt(5)
		if err != nil || prod.Amount() != 500 {
			t.Errorf("expected 500, got %v, err: %v", prod, err)
		}
		_, err = money.FromRials(math.MaxInt64).MulInt(2)
		if err != money.ErrOverflow {
			t.Errorf("expected ErrOverflow for MulInt overflow, got %v", err)
		}

		// Cmp
		cmp, err := m.Cmp(money.FromRials(50))
		if err != nil || cmp != 1 {
			t.Errorf("expected 1, got %d, err: %v", cmp, err)
		}
		cmp, err = m.Cmp(money.FromRials(200))
		if err != nil || cmp != -1 {
			t.Errorf("expected -1, got %d, err: %v", cmp, err)
		}
		cmp, err = m.Cmp(money.FromRials(100))
		if err != nil || cmp != 0 {
			t.Errorf("expected 0, got %d, err: %v", cmp, err)
		}

		// String
		if s := m.String(); s != "100 IRR" {
			t.Errorf("expected '100 IRR', got %q", s)
		}
	})
}

func TestMoneyFormatting(t *testing.T) {
	vectors := loadFormatVectors(t)
	for _, v := range vectors {
		amount, err := strconv.ParseInt(v.Rials, 10, 64)
		if err != nil {
			t.Fatalf("invalid test vector rials: %v", v.Rials)
		}
		m := money.FromRials(amount)
		rialDisplay := m.FormatRialFa()
		if rialDisplay != v.RialDisplayFa {
			t.Errorf("amount %s Rial: expected %q, got %q", v.Rials, v.RialDisplayFa, rialDisplay)
		}
		tomanDisplay := m.FormatTomanFa()
		if tomanDisplay != v.TomanDisplayFa {
			t.Errorf("amount %s Toman: expected %q, got %q", v.Rials, v.TomanDisplayFa, tomanDisplay)
		}
	}
}

func TestMoneyJSONMarshaling(t *testing.T) {
	m := money.FromRials(1250000)
	b, err := json.Marshal(m)
	if err != nil {
		t.Fatalf("marshal error: %v", err)
	}
	wantIRR := `{"amount_minor":"1250000","currency":"IRR"}`
	if string(b) != wantIRR {
		t.Errorf("expected %s, got %s", wantIRR, string(b))
	}

	var parsed money.Money
	if err := json.Unmarshal([]byte(wantIRR), &parsed); err != nil {
		t.Fatalf("unmarshal error: %v", err)
	}
	if parsed.Amount() != 1250000 || parsed.Currency() != money.CurrencyIRR {
		t.Errorf("unexpected parsed money: %+v", parsed)
	}

	// USD round-trip must preserve currency
	usd, err := money.New(4200, money.CurrencyUSD)
	if err != nil {
		t.Fatalf("New USD error: %v", err)
	}
	usdBytes, err := json.Marshal(usd)
	if err != nil {
		t.Fatalf("marshal USD error: %v", err)
	}
	var parsedUSD money.Money
	if err := json.Unmarshal(usdBytes, &parsedUSD); err != nil {
		t.Fatalf("unmarshal USD error: %v", err)
	}
	if parsedUSD.Amount() != 4200 || parsedUSD.Currency() != money.CurrencyUSD {
		t.Errorf("unexpected parsed USD money: %+v", parsedUSD)
	}

	// Rejection of float and invalid currency
	var floatParsed money.Money
	if err := json.Unmarshal([]byte(`{"amount_minor":"1250000.50","currency":"IRR"}`), &floatParsed); err == nil {
		t.Errorf("expected error when unmarshaling float, got nil")
	}
	if err := json.Unmarshal([]byte(`1250000.50`), &floatParsed); err == nil {
		t.Errorf("expected error when unmarshaling bare float, got nil")
	}
	if err := json.Unmarshal([]byte(`{"amount_minor":"100","currency":"XYZ"}`), &floatParsed); err == nil {
		t.Errorf("expected error when unmarshaling invalid currency, got nil")
	}
}

func TestMoneyPropertyBased(t *testing.T) {
	rapid.Check(t, func(rt *rapid.T) {
		a := rapid.Int64().Draw(rt, "a")
		b := rapid.Int64().Draw(rt, "b")
		c := rapid.Int64().Draw(rt, "c")

		ma := money.FromRials(a)
		mb := money.FromRials(b)
		mc := money.FromRials(c)

		// Identity: a + 0 == a
		zero := money.FromRials(0)
		idRes, err := ma.Add(zero)
		if err != nil || idRes.Amount() != ma.Amount() {
			rt.Fatalf("identity failed for %d", a)
		}

		// Inverse: a + (-a) == 0 (for a != MinInt64)
		if a != math.MinInt64 {
			negA, _ := ma.Neg()
			invRes, err := ma.Add(negA)
			if err != nil || invRes.Amount() != 0 {
				rt.Fatalf("inverse failed for %d", a)
			}
		}

		// Associativity: (a + b) + c == a + (b + c) if no overflows
		ab, errAB := ma.Add(mb)
		bc, errBC := mb.Add(mc)
		if errAB == nil && errBC == nil {
			left, errLeft := ab.Add(mc)
			right, errRight := ma.Add(bc)
			if errLeft == nil && errRight == nil {
				if left.Amount() != right.Amount() {
					rt.Fatalf("associativity failed: (%d+%d)+%d != %d+(%d+%d)", a, b, c, a, b, c)
				}
			}
		}
	})
}

func TestMoney_AllocateMethod(t *testing.T) {
	m := money.FromRials(1000)
	parts, err := m.Allocate([]int64{1, 1, 1})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(parts) != 3 {
		t.Fatalf("expected 3 parts, got %d", len(parts))
	}
	if parts[0].Amount() != 334 || parts[1].Amount() != 333 || parts[2].Amount() != 333 {
		t.Errorf("unexpected allocation: %v", parts)
	}

	// Test UnmarshalJSON error
	var invalidM money.Money
	if err := invalidM.UnmarshalJSON([]byte(`{"amount_minor":"invalid"}`)); err == nil {
		t.Errorf("expected error unmarshaling invalid json, got nil")
	}
}
