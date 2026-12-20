package catalog

import (
	"errors"
	"fmt"
	"math"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode"
)

var (
	jalaliDateRe = regexp.MustCompile(`^(\d{2}|\d{4})[/-](\d{1,2})[/-](\d{1,2})$`)
	timeHMRe     = regexp.MustCompile(`^(\d{1,2}):(\d{2})(?::\d{2})?$`)
	tehranOffset = time.FixedZone("Asia/Tehran", 3*3600+30*60)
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
// Supported normalizers: persian_digits, strip_separators, toman_to_rial, trim,
// direction_map (a field's `map`), jalali_date, time_hm and merchant_clean.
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
		compare("merchant", "merchant_text", want.MerchantText)
	}
	if want.OccurredAt != "" {
		wantTime, perr := time.Parse(time.RFC3339, want.OccurredAt)
		if perr != nil {
			fail("occurred_at: invalid expected RFC3339 %q: %w", want.OccurredAt, perr)
		} else {
			dateStr, ok, derr := value("date")
			switch {
			case !ok:
				fail("expects occurred_at but the template has no date field")
			case derr != nil:
				fail("date: %w", derr)
			default:
				timeStr, hasTime, terr := value("time")
				if terr != nil {
					fail("time: %w", terr)
				} else {
					if !hasTime {
						timeStr = ""
					}
					gotTime, cerr := jalaliDateTimeToUTC(dateStr, timeStr)
					if cerr != nil {
						fail("occurred_at: %w", cerr)
					} else if !gotTime.Equal(wantTime) {
						fail("occurred_at = %s, want %s", gotTime.Format(time.RFC3339), wantTime.Format(time.RFC3339))
					}
				}
			}
		}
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
		case "jalali_date":
			norm, err := NormalizeJalaliDate(v)
			if err != nil {
				return "", err
			}
			v = norm
		case "time_hm":
			norm, err := NormalizeTimeHM(v)
			if err != nil {
				return "", err
			}
			v = norm
		case "merchant_clean":
			v = NormalizeMerchantClean(v)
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

// NormalizeJalaliDate parses a Jalali date (YY/MM/DD, YYYY/MM/DD, or dash
// separated, with Persian/Arabic/ASCII digits), validates calendar bounds and
// leap years, and returns canonical YYYY-MM-DD.
func NormalizeJalaliDate(raw string) (string, error) {
	s := strings.TrimSpace(ToASCIIDigits(raw))
	m := jalaliDateRe.FindStringSubmatch(s)
	if m == nil {
		return "", fmt.Errorf("jalali_date: invalid format %q", raw)
	}
	y, err := strconv.Atoi(m[1])
	if err != nil {
		return "", fmt.Errorf("jalali_date: invalid year in %q", raw)
	}
	if len(m[1]) == 2 {
		y += 1400
	}
	mo, err := strconv.Atoi(m[2])
	if err != nil {
		return "", fmt.Errorf("jalali_date: invalid month in %q", raw)
	}
	d, err := strconv.Atoi(m[3])
	if err != nil {
		return "", fmt.Errorf("jalali_date: invalid day in %q", raw)
	}
	maxDay := jalaliMonthLength(y, mo)
	if mo < 1 || mo > 12 {
		return "", fmt.Errorf("jalali_date: month %d out of range in %q", mo, raw)
	}
	if d < 1 || d > maxDay {
		return "", fmt.Errorf("jalali_date: day %d out of range for %04d-%02d", d, y, mo)
	}
	return fmt.Sprintf("%04d-%02d-%02d", y, mo, d), nil
}

// NormalizeTimeHM parses H:MM, HH:MM, or HH:MM:SS (Persian/Arabic/ASCII digits)
// and returns canonical HH:MM.
func NormalizeTimeHM(raw string) (string, error) {
	s := strings.TrimSpace(ToASCIIDigits(raw))
	m := timeHMRe.FindStringSubmatch(s)
	if m == nil {
		return "", fmt.Errorf("time_hm: invalid format %q", raw)
	}
	h, err := strconv.Atoi(m[1])
	if err != nil || h < 0 || h > 23 {
		return "", fmt.Errorf("time_hm: hour out of range in %q", raw)
	}
	min, err := strconv.Atoi(m[2])
	if err != nil || min < 0 || min > 59 {
		return "", fmt.Errorf("time_hm: minute out of range in %q", raw)
	}
	return fmt.Sprintf("%02d:%02d", h, min), nil
}

// NormalizeMerchantClean normalizes Arabic letters to Persian equivalents,
// collapses whitespace runs to a single ASCII space, and trims leading/trailing
// whitespace and noise punctuation.
func NormalizeMerchantClean(raw string) string {
	var b strings.Builder
	b.Grow(len(raw))
	for _, r := range raw {
		switch r {
		case '\u064A': // Arabic Yeh -> Persian Yeh
			b.WriteRune('\u06CC')
		case '\u0643': // Arabic Kaf -> Persian Kaf
			b.WriteRune('\u06A9')
		case '\u0629': // Arabic Teh Marbuta -> Heh
			b.WriteRune('\u0647')
		default:
			if unicode.IsSpace(r) {
				b.WriteByte(' ')
			} else {
				b.WriteRune(r)
			}
		}
	}
	collapsed := strings.Join(strings.Fields(b.String()), " ")
	return strings.TrimFunc(collapsed, func(r rune) bool {
		if unicode.IsSpace(r) {
			return true
		}
		switch r {
		case ':', '-', '_', '*', '•', '،', '.', '/', '\\':
			return true
		}
		return false
	})
}

func jalaliDateTimeToUTC(dateStr, timeStr string) (time.Time, error) {
	normDate, err := NormalizeJalaliDate(dateStr)
	if err != nil {
		return time.Time{}, err
	}
	parts := strings.Split(normDate, "-")
	jy, _ := strconv.Atoi(parts[0])
	jm, _ := strconv.Atoi(parts[1])
	jd, _ := strconv.Atoi(parts[2])

	hour, min := 0, 0
	if strings.TrimSpace(timeStr) != "" {
		normTime, err := NormalizeTimeHM(timeStr)
		if err != nil {
			return time.Time{}, err
		}
		tp := strings.Split(normTime, ":")
		hour, _ = strconv.Atoi(tp[0])
		min, _ = strconv.Atoi(tp[1])
	}

	gy, gm, gd := jalaliToGregorian(jy, jm, jd)
	local := time.Date(gy, time.Month(gm), gd, hour, min, 0, 0, tehranOffset)
	return local.UTC(), nil
}

// isJalaliLeapYear implements the astronomical/33-year Birashk cycle matching
// Dart's shamsi_date package for modern years (including 1399, 1403, 1408).
func isJalaliLeapYear(jy int) bool {
	// Breaks match the Iranian calendar algorithm used by shamsi_date.
	breaks := []int{-61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178}
	jp := breaks[0]
	jump := 0
	for i := 1; i < len(breaks); i++ {
		jm := breaks[i]
		jump = jm - jp
		if jy < jm {
			break
		}
		jp = jm
	}
	n := jy - jp
	if jump-n < 6 {
		n = n - jump + ((jump + 4) / 33 * 33)
	}
	leap := (((n + 1) % 33) - 1) % 4
	if leap == -1 {
		leap = 4
	}
	return leap == 0
}

func jalaliMonthLength(jy, jm int) int {
	if jm >= 1 && jm <= 6 {
		return 31
	}
	if jm >= 7 && jm <= 11 {
		return 30
	}
	if jm == 12 {
		if isJalaliLeapYear(jy) {
			return 30
		}
		return 29
	}
	return 0
}

// jalaliToGregorian converts a valid Jalali date (jy, jm, jd) to Gregorian (gy, gm, gd).
// Standard Kazimierz M. Borkowski algorithm matching shamsi_date.
func jalaliToGregorian(jy, jm, jd int) (int, int, int) {
	jy += 1595
	days := -355668 + (365 * jy) + ((jy / 33) * 8) + (((jy % 33) + 3) / 4) + jd
	if jm < 7 {
		days += (jm - 1) * 31
	} else {
		days += ((jm - 7) * 30) + 186
	}
	gy := 400 * (days / 146097)
	days %= 146097
	if days > 36524 {
		days--
		gy += 100 * (days / 36524)
		days %= 36524
		if days >= 365 {
			days++
		}
	}
	gy += 4 * (days / 1461)
	days %= 1461
	if days > 365 {
		gy += (days - 1) / 365
		days = (days - 1) % 365
	}
	gd := days + 1
	salA := [13]int{0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
	if (gy%4 == 0 && gy%100 != 0) || (gy%400 == 0) {
		salA[2] = 29
	}
	gm := 1
	for gm <= 12 && gd > salA[gm] {
		gd -= salA[gm]
		gm++
	}
	return gy, gm, gd
}
