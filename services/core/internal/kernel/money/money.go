package money

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
)

type Currency string

const (
	CurrencyIRR Currency = "IRR"
	CurrencyUSD Currency = "USD"
)

var (
	ErrCurrencyMismatch = errors.New("currency mismatch")
	ErrOverflow         = errors.New("monetary arithmetic overflow")
	ErrInvalidCurrency  = errors.New("unsupported currency")
	ErrNonInteger       = errors.New("monetary amount must be an integer")
	ErrInvalidAmount    = errors.New("invalid monetary amount")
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
	return FromMinor(amount, curr)
}

// FromMinor creates a Money instance from minor units with explicit currency validation.
func FromMinor(amount int64, curr Currency) (Money, error) {
	if curr != CurrencyIRR && curr != CurrencyUSD {
		return Money{}, ErrInvalidCurrency
	}
	return Money{amount: amount, currency: curr}, nil
}

// ParseMinor parses a minor-unit integer string accepting ASCII ('0'-'9') and
// Persian ('۰'-'۹') digits, optional leading '-', and optional ',' or '٬'
// thousands separators. Rejects decimals, exponents, whitespace, >19 digits,
// and malformed separators.
func ParseMinor(s string) (int64, error) {
	if s == "" {
		return 0, ErrInvalidAmount
	}

	var sb strings.Builder
	sb.Grow(len(s))

	runes := []rune(s)
	idx := 0
	if runes[0] == '-' {
		sb.WriteByte('-')
		idx = 1
		if idx == len(runes) {
			return 0, ErrInvalidAmount
		}
	}

	digitCount := 0
	prevSep := true // disallow leading separator right after start or '-'
	for ; idx < len(runes); idx++ {
		r := runes[idx]
		switch {
		case r >= '0' && r <= '9':
			sb.WriteByte(byte(r))
			digitCount++
			prevSep = false
		case r >= '۰' && r <= '۹':
			sb.WriteByte(byte('0' + (r - '۰')))
			digitCount++
			prevSep = false
		case r == ',' || r == '٬':
			if prevSep {
				return 0, ErrInvalidAmount
			}
			prevSep = true
		default:
			return 0, ErrInvalidAmount
		}
	}

	if prevSep || digitCount == 0 || digitCount > 19 {
		return 0, ErrInvalidAmount
	}

	val, err := strconv.ParseInt(sb.String(), 10, 64)
	if err != nil {
		if errors.Is(err, strconv.ErrRange) {
			return 0, ErrOverflow
		}
		return 0, ErrInvalidAmount
	}
	return val, nil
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
	if (m.amount == math.MinInt64 && factor == -1) || (m.amount == -1 && factor == math.MinInt64) {
		return Money{}, ErrOverflow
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

type moneyJSON struct {
	AmountMinor string   `json:"amount_minor"`
	Currency    Currency `json:"currency"`
}

func (m Money) MarshalJSON() ([]byte, error) {
	if m.currency != CurrencyIRR && m.currency != CurrencyUSD {
		return nil, ErrInvalidCurrency
	}
	return json.Marshal(moneyJSON{
		AmountMinor: strconv.FormatInt(m.amount, 10),
		Currency:    m.currency,
	})
}

func (m *Money) UnmarshalJSON(data []byte) error {
	trimmed := bytes.TrimSpace(data)
	if len(trimmed) == 0 || trimmed[0] != '{' {
		return ErrNonInteger
	}

	var raw moneyJSON
	dec := json.NewDecoder(bytes.NewReader(trimmed))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&raw); err != nil {
		return ErrNonInteger
	}

	if strings.ContainsRune(raw.AmountMinor, '.') {
		return ErrNonInteger
	}
	val, err := strconv.ParseInt(raw.AmountMinor, 10, 64)
	if err != nil {
		return ErrNonInteger
	}

	parsed, err := FromMinor(val, raw.Currency)
	if err != nil {
		return err
	}
	*m = parsed
	return nil
}
