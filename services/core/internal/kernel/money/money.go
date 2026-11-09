package money

import (
	"bytes"
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
)

type Currency string

const (
	CurrencyIRR Currency = "IRR"
)

var (
	ErrCurrencyMismatch = errors.New("currency mismatch")
	ErrOverflow         = errors.New("monetary arithmetic overflow")
	ErrInvalidCurrency  = errors.New("unsupported currency")
	ErrNonInteger       = errors.New("monetary amount must be an integer")
)

// Money represents a monetary value with an exact int64 minor unit (Rials).
type Money struct {
	amount   int64
	currency Currency
}

// FromRials creates a Money instance in Iranian Rials (IRR).
func FromRials(amount int64) Money {
	return Money{amount: amount, currency: CurrencyIRR}
}

// FromTomans creates a Money instance from Tomans (1 Toman = 10 Rials).
func FromTomans(tomans int64) (Money, error) {
	if tomans > math.MaxInt64/10 || tomans < math.MinInt64/10 {
		return Money{}, ErrOverflow
	}
	return Money{amount: tomans * 10, currency: CurrencyIRR}, nil
}

// New creates a Money instance with explicit currency validation.
func New(amount int64, curr Currency) (Money, error) {
	if curr != CurrencyIRR {
		return Money{}, ErrInvalidCurrency
	}
	return Money{amount: amount, currency: curr}, nil
}

func (m Money) Amount() int64 {
	return m.amount
}

func (m Money) Currency() Currency {
	return m.currency
}

func (m Money) IsZero() bool {
	return m.amount == 0
}

func (m Money) IsPositive() bool {
	return m.amount > 0
}

func (m Money) IsNegative() bool {
	return m.amount < 0
}

func (m Money) Add(other Money) (Money, error) {
	if m.currency != other.currency {
		return Money{}, ErrCurrencyMismatch
	}
	if (other.amount > 0 && m.amount > math.MaxInt64-other.amount) ||
		(other.amount < 0 && m.amount < math.MinInt64-other.amount) {
		return Money{}, ErrOverflow
	}
	return Money{amount: m.amount + other.amount, currency: m.currency}, nil
}

func (m Money) Sub(other Money) (Money, error) {
	if m.currency != other.currency {
		return Money{}, ErrCurrencyMismatch
	}
	if (other.amount < 0 && m.amount > math.MaxInt64+other.amount) ||
		(other.amount > 0 && m.amount < math.MinInt64+other.amount) {
		return Money{}, ErrOverflow
	}
	return Money{amount: m.amount - other.amount, currency: m.currency}, nil
}

func (m Money) Neg() (Money, error) {
	if m.amount == math.MinInt64 {
		return Money{}, ErrOverflow
	}
	return Money{amount: -m.amount, currency: m.currency}, nil
}

func (m Money) MulInt(factor int64) (Money, error) {
	if m.amount == 0 || factor == 0 {
		return Money{amount: 0, currency: m.currency}, nil
	}
	prod := m.amount * factor
	if prod/factor != m.amount {
		return Money{}, ErrOverflow
	}
	return Money{amount: prod, currency: m.currency}, nil
}

func (m Money) Cmp(other Money) (int, error) {
	if m.currency != other.currency {
		return 0, ErrCurrencyMismatch
	}
	if m.amount < other.amount {
		return -1, nil
	}
	if m.amount > other.amount {
		return 1, nil
	}
	return 0, nil
}

func (m Money) String() string {
	return fmt.Sprintf("%d %s", m.amount, m.currency)
}

func toPersianDigits(s string) string {
	persianDigits := [10]rune{'۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'}
	var sb strings.Builder
	for _, r := range s {
		if r >= '0' && r <= '9' {
			sb.WriteRune(persianDigits[r-'0'])
		} else {
			sb.WriteRune(r)
		}
	}
	return sb.String()
}

func formatWithThousandsSeparator(n int64) string {
	var isNeg bool
	var str string
	if n < 0 {
		isNeg = true
		if n == math.MinInt64 {
			str = "9223372036854775808"
		} else {
			str = strconv.FormatInt(-n, 10)
		}
	} else {
		str = strconv.FormatInt(n, 10)
	}

	var parts []string
	for len(str) > 3 {
		parts = append([]string{str[len(str)-3:]}, parts...)
		str = str[:len(str)-3]
	}
	if len(str) > 0 {
		parts = append([]string{str}, parts...)
	}
	formatted := strings.Join(parts, "٬")
	persian := toPersianDigits(formatted)
	if isNeg {
		return "-" + persian
	}
	return persian
}

// FormatRialFa returns the Persian-formatted string with Persian digits and thousands separator.
func (m Money) FormatRialFa() string {
	return formatWithThousandsSeparator(m.amount)
}

// FormatTomanFa returns the Persian-formatted Toman string (truncated towards zero per FR-036).
func (m Money) FormatTomanFa() string {
	tomans := m.amount / 10
	var isNeg bool
	if m.amount < 0 {
		isNeg = true
		if tomans < 0 {
			tomans = -tomans
		}
	}
	res := formatWithThousandsSeparator(tomans)
	if isNeg && !strings.HasPrefix(res, "-") {
		return "-" + res
	}
	return res
}

func (m Money) MarshalJSON() ([]byte, error) {
	return []byte(strconv.FormatInt(m.amount, 10)), nil
}

func (m *Money) UnmarshalJSON(data []byte) error {
	data = bytes.TrimSpace(data)
	if bytes.ContainsRune(data, '.') {
		return ErrNonInteger
	}
	val, err := strconv.ParseInt(string(data), 10, 64)
	if err != nil {
		return ErrNonInteger
	}
	m.amount = val
	m.currency = CurrencyIRR
	return nil
}
