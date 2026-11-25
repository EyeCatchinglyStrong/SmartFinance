package money

import (
	"math"
	"strconv"
	"strings"
)

// PersianDigits maps ASCII digits 0-9 to their Persian equivalents.
var PersianDigits = [10]rune{'۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'}

// ToPersianDigits converts ASCII digits '0'-'9' in s to Persian digits '۰'-'۹'.
func ToPersianDigits(s string) string {
	var sb strings.Builder
	for _, r := range s {
		if r >= '0' && r <= '9' {
			sb.WriteRune(PersianDigits[r-'0'])
		} else {
			sb.WriteRune(r)
		}
	}
	return sb.String()
}

// FormatWithThousandsSeparator formats an int64 with Persian thousands separator (٬) and Persian digits.
func FormatWithThousandsSeparator(n int64) string {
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
	persian := ToPersianDigits(formatted)
	if isNeg {
		return "-" + persian
	}
	return persian
}

// FormatRialFa formats a Rial amount into a Persian display string with grouping.
func FormatRialFa(rials int64) string {
	return FormatWithThousandsSeparator(rials)
}

// FormatTomanFa formats a Rial amount into a Persian Toman display string.
// Truncates towards zero per FR-036 (Toman = rials / 10).
func FormatTomanFa(rials int64) string {
	tomans := rials / 10
	var isNeg bool
	if rials < 0 {
		isNeg = true
		if tomans < 0 {
			tomans = -tomans
		}
	}
	res := FormatWithThousandsSeparator(tomans)
	if isNeg && !strings.HasPrefix(res, "-") {
		return "-" + res
	}
	return res
}

// FormatRialFa returns the Persian-formatted string with Persian digits and thousands separator for Money.
func (m Money) FormatRialFa() string {
	return FormatRialFa(m.amount)
}

// FormatTomanFa returns the Persian-formatted Toman string (truncated towards zero per FR-036) for Money.
func (m Money) FormatTomanFa() string {
	return FormatTomanFa(m.amount)
}
