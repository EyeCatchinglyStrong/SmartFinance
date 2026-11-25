package catalog

import (
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
)

// ErrUnsupportedNormalizer is returned when a fixture needs a normalizer that
// the Go engine does not implement yet. A bundle that hits it is not verified,
// so RunFixtures reports it as a failure instead of skipping the fixture.
var ErrUnsupportedNormalizer = errors.New("normalizer not implemented in the Go validator")

// RunFixtures runs every fixture of every template in
// b and compares the extracted values with `expect` (FR-031). The input first
// has its digits converted to ASCII, then the pattern is matched, then each
// field's normalizers run in order (research R2). Only the values named in
// `expect` are compared. It returns one error per failing fixture.
//
// Supported normalizers: persian_digits, strip_separators, toman_to_rial, trim
// and direction_map (a field's `map`). jalali_date, time_hm and merchant_clean
// are not implemented yet: a fixture that expects occurred_at or merchant_text
// from a template using them fails with ErrUnsupportedNormalizer.
func RunFixtures(b *Bundle) []error {
	var errs []error
	for _, t := range b.Templates {
		re, err := CompilePattern(t.Pattern)
		if err != nil {
			errs = append(errs, fmt.Errorf("template %q: pattern: %w", t.ID, err))
			continue
		}
		for i, fx := range t.Fixtures {
			if err := runFixture(t, re.SubexpNames(), re.FindStringSubmatch(ToASCIIDigits(fx.Input)), fx); err != nil {
				errs = append(errs, fmt.Errorf("template %q fixture %d: %w", t.ID, i+1, err))
			}
		}
	}
	return errs
}

func runFixture(t Template, names, match []string, fx Fixture) error {
	if match == nil {
		return errors.New("pattern does not match the input")
	}
	groups := map[string]string{}
	for i, n := range names {
		if n != "" && i < len(match) {
			groups[n] = match[i]
		}
	}
	value := func(field string) (string, bool, error) {
		f, ok := t.Fields[field]
		if !ok {
			return "", false, nil
		}
		v, err := applyField(f, groups[f.Group])
		return v, true, err
	}

	var errs []error
	fail := func(format string, args ...any) { errs = append(errs, fmt.Errorf(format, args...)) }
	want := fx.Expect

	// amount_minor
	if v, ok, err := value("amount"); !ok {
		fail("template has no amount field")
	} else if err != nil {
		fail("amount: %w", err)
	} else if n, perr := strconv.ParseInt(v, 10, 64); perr != nil {
		fail("amount %q is not an integer", v)
	} else if n != want.AmountMinor {
		fail("amount_minor = %d, want %d", n, want.AmountMinor)
	}

	// direction
	if v, ok, err := value("direction"); !ok {
		fail("template has no direction field")
	} else if err != nil {
		fail("direction: %w", err)
	} else if v != want.Direction {
		fail("direction = %q, want %q", v, want.Direction)
	}

	compare := func(field, label, wantVal string) {
		if wantVal == "" {
			return
		}
		v, ok, err := value(field)
		switch {
		case !ok:
			fail("expects %s but the template has no %s field", label, field)
		case err != nil:
			fail("%s: %w", label, err)
		case v != wantVal:
			fail("%s = %q, want %q", label, v, wantVal)
		}
	}
	compare("last4", "last4", want.Last4)
	compare("counterparty", "counterparty_name", want.CounterpartyName)
	compare("reference", "reference_code", want.ReferenceCode)

	if want.BalanceAfter != nil {
		if v, ok, err := value("balance"); !ok {
			fail("expects balance_after_minor but the template has no balance field")
		} else if err != nil {
			fail("balance: %w", err)
		} else if n, perr := strconv.ParseInt(v, 10, 64); perr != nil || n != *want.BalanceAfter {
			fail("balance_after_minor = %q, want %d", v, *want.BalanceAfter)
		}
	}

	if want.MerchantText != "" {
		fail("merchant_text: %w (merchant_clean)", ErrUnsupportedNormalizer)
	}
	if want.OccurredAt != "" {
		fail("occurred_at: %w (jalali_date, time_hm)", ErrUnsupportedNormalizer)
	}
	if want.Type != "" && t.Type != "from_direction" && t.Type != want.Type {
		fail("type = %q, want %q", t.Type, want.Type)
	}
	return errors.Join(errs...)
}

// applyField runs a field's normalizers on the captured text, then its map.
func applyField(f Field, raw string) (string, error) {
	v := raw
	for _, n := range f.Normalize {
		switch n {
		case "persian_digits":
			v = ToASCIIDigits(v)
		case "strip_separators":
			v = stripSeparators(v)
		case "toman_to_rial":
			num, err := strconv.ParseInt(strings.TrimSpace(v), 10, 64)
			if err != nil {
				return "", fmt.Errorf("toman_to_rial: %q is not an integer", v)
			}
			if num > math.MaxInt64/10 || num < math.MinInt64/10 {
				return "", fmt.Errorf("toman_to_rial: %d overflows", num)
			}
			v = strconv.FormatInt(num*10, 10)
		case "trim":
			v = strings.TrimSpace(v)
		case "direction_map":
			// The mapping itself is the field's `map`, applied below.
		case "jalali_date", "time_hm", "merchant_clean":
			return "", fmt.Errorf("%s: %w", n, ErrUnsupportedNormalizer)
		default:
			return "", fmt.Errorf("unknown normalizer %q", n)
		}
	}
	if len(f.Map) > 0 {
		mapped, ok := f.Map[v]
		if !ok {
			return "", fmt.Errorf("%q is not in the field's map", v)
		}
		v = mapped
	}
	return v, nil
}

// ToASCIIDigits converts Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII.
// Templates are matched against text that went through this first.
func ToASCIIDigits(s string) string {
	return strings.Map(func(r rune) rune {
		switch {
		case r >= '۰' && r <= '۹':
			return r - '۰' + '0'
		case r >= '٠' && r <= '٩':
			return r - '٠' + '0'
		}
		return r
	}, s)
}

// stripSeparators removes thousands separators and spaces from a number:
// ASCII comma, Arabic comma, Arabic thousands separator and spaces.
func stripSeparators(s string) string {
	return strings.Map(func(r rune) rune {
		switch r {
		case ',', '،', '٬', ' ', ' ', '‌':
			return -1
		}
		return r
	}, s)
}
