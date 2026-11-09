package money_test

import (
	"encoding/json"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
	"pgregory.net/rapid"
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
	bytes, err := json.Marshal(m)
	if err != nil {
		t.Fatalf("marshal error: %v", err)
	}
	if string(bytes) != "1250000" {
		t.Errorf("expected \"1250000\", got %s", string(bytes))
	}

	var parsed money.Money
	if err := json.Unmarshal([]byte("1250000"), &parsed); err != nil {
		t.Fatalf("unmarshal error: %v", err)
	}
	if parsed.Amount() != 1250000 || parsed.Currency() != money.CurrencyIRR {
		t.Errorf("unexpected parsed money: %+v", parsed)
	}

	// Rejection of float
	var floatParsed money.Money
	if err := json.Unmarshal([]byte("1250000.50"), &floatParsed); err == nil {
		t.Errorf("expected error when unmarshaling float, got nil")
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
