// Package scrub removes personal data from free text before it is logged or sent
// to another service (INV-2). It mirrors the Dart SmsScrubber in
// apps/mobile/lib/ingestion/privacy/scrubber.dart and both are tested against
// testdata/scrubber-vectors.json.
//
// Go's regexp (RE2) has no look-around, so the boundary rules that the Dart code
// writes as (?<!...) and (?!...) are checked by hand around each match.
package scrub

import (
	"regexp"
	"strings"
	"unicode"
	"unicode/utf8"
)

// Mask replaces every removed value.
const Mask = "[redacted]"

var (
	ibanRe    = regexp.MustCompile(`(?i)IR(?:[ \t-]*[0-9]){24}`)
	cardRe    = regexp.MustCompile(`(?:[0-9][ \t-]?){15}[0-9]`)
	phoneRe   = regexp.MustCompile(`(?:(?:\+98|0098|0)[ \t-]*)?9(?:[ \t-]*[0-9]){9}`)
	accountRe = regexp.MustCompile(`[0-9]{2,4}[-.][0-9]{2,4}[-.][0-9]{4,10}`)
	spacesRe  = regexp.MustCompile(`\s+`)
)

// Scrubber masks card numbers, IBANs, mobile numbers, account numbers and the
// names that follow configured markers such as «به نام».
type Scrubber struct {
	markerRes []*regexp.Regexp
}

// New builds a Scrubber. Blank markers are ignored.
func New(nameMarkers ...string) *Scrubber {
	s := &Scrubber{}
	for _, m := range nameMarkers {
		m = strings.TrimSpace(m)
		if m == "" {
			continue
		}
		s.markerRes = append(s.markerRes, regexp.MustCompile(
			regexp.QuoteMeta(m)+
				`[ \t]*[:：]?\s*([\p{L}\p{M}\x{200c}]+(?:[ \t]+[\p{L}\p{M}\x{200c}]+){0,2})`))
	}
	return s
}

// Scrub masks personal data in text. counterparty is the person's name when the
// caller already knows it; every occurrence is masked, tolerating ZWNJ or spaces
// between its words.
func (s *Scrubber) Scrub(text, counterparty string) string {
	result := NormalizeDigits(text)

	if name := strings.TrimSpace(counterparty); name != "" {
		tokens := spacesRe.Split(NormalizeDigits(name), -1)
		for i, tok := range tokens {
			tokens[i] = regexp.QuoteMeta(tok)
		}
		re := regexp.MustCompile(strings.Join(tokens, `[\s\x{200c}]+`))
		result = re.ReplaceAllString(result, Mask)
	}

	for _, re := range s.markerRes {
		result = replaceMarked(result, re)
	}

	result = replaceBounded(result, ibanRe, isAlnumASCII, isAlnumASCII, func(string) string { return Mask })
	result = replaceBounded(result, cardRe, isASCIIDigit, isASCIIDigit, func(m string) string {
		if luhnValid(onlyDigits(m)) {
			return Mask
		}
		return m
	})
	result = replaceBounded(result, phoneRe, isASCIIDigit, isASCIIDigit, func(string) string { return Mask })
	result = replaceBounded(result, accountRe, isASCIIDigit, isASCIIDigit, func(string) string { return Mask })
	return result
}

// NormalizeDigits converts Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII.
func NormalizeDigits(s string) string {
	var b strings.Builder
	b.Grow(len(s))
	for _, r := range s {
		switch {
		case r >= '۰' && r <= '۹':
			b.WriteByte(byte('0' + (r - '۰')))
		case r >= '٠' && r <= '٩':
			b.WriteByte(byte('0' + (r - '٠')))
		default:
			b.WriteRune(r)
		}
	}
	return b.String()
}

// replaceMarked masks the name that follows a marker, keeping the marker itself.
// A marker only counts when it does not continue a longer word.
func replaceMarked(text string, re *regexp.Regexp) string {
	var out strings.Builder
	pos := 0
	for pos <= len(text) {
		loc := re.FindStringSubmatchIndex(text[pos:])
		if loc == nil {
			break
		}
		start, end := pos+loc[0], pos+loc[1]
		nameStart := pos + loc[2]
		if r, _ := utf8.DecodeLastRuneInString(text[:start]); start > 0 && (unicode.IsLetter(r) || unicode.IsMark(r)) {
			// Not a standalone marker: step past this start and search again.
			_, size := utf8.DecodeRuneInString(text[start:])
			out.WriteString(text[pos : start+size])
			pos = start + size
			continue
		}
		out.WriteString(text[pos:nameStart])
		out.WriteString(Mask)
		pos = end
	}
	out.WriteString(text[pos:])
	return out.String()
}

// replaceBounded replaces regexp matches whose neighbours pass the boundary
// checks (the equivalent of look-behind and look-ahead).
func replaceBounded(text string, re *regexp.Regexp, badBefore, badAfter func(rune) bool, repl func(string) string) string {
	var out strings.Builder
	pos := 0
	for pos <= len(text) {
		loc := re.FindStringIndex(text[pos:])
		if loc == nil {
			break
		}
		start, end := pos+loc[0], pos+loc[1]
		before, _ := utf8.DecodeLastRuneInString(text[:start])
		after, _ := utf8.DecodeRuneInString(text[end:])
		if (start > 0 && badBefore(before)) || (end < len(text) && badAfter(after)) {
			_, size := utf8.DecodeRuneInString(text[start:])
			out.WriteString(text[pos : start+size])
			pos = start + size
			continue
		}
		out.WriteString(text[pos:start])
		out.WriteString(repl(text[start:end]))
		pos = end
	}
	out.WriteString(text[pos:])
	return out.String()
}

func isASCIIDigit(r rune) bool { return r >= '0' && r <= '9' }

func isAlnumASCII(r rune) bool {
	return isASCIIDigit(r) || (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z')
}

func onlyDigits(s string) string {
	var b strings.Builder
	for _, r := range s {
		if isASCIIDigit(r) {
			b.WriteRune(r)
		}
	}
	return b.String()
}

func luhnValid(digits string) bool {
	sum := 0
	for i := len(digits) - 1; i >= 0; i-- {
		v := int(digits[i] - '0')
		if (len(digits)-1-i)%2 == 1 {
			v *= 2
			if v > 9 {
				v -= 9
			}
		}
		sum += v
	}
	return sum%10 == 0
}
