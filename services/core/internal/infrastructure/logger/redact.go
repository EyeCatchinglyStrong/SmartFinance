package logger

import (
	"fmt"
	"log/slog"
	"regexp"
	"strings"

	infracrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

var (
	// Sensitive attribute keys whose values are always redacted (FR-054, FR-055).
	sensitiveKeys = map[string]struct{}{
		"authorization":  {},
		"cookie":         {},
		"set-cookie":     {},
		"password":       {},
		"passcode":       {},
		"pin":            {},
		"secret":         {},
		"token":          {},
		"access_token":   {},
		"refresh_token":  {},
		"otp":            {},
		"otp_code":       {},
		"body":           {},
		"request_body":   {},
		"response_body":  {},
		"raw_sms":        {},
		"raw_body":       {},
		"sms_body":       {},
		"address":        {},
		"wallet_address": {},
		"crypto_address": {},
	}

	bearerRegex = regexp.MustCompile(`(?i)\bBearer\s+[A-Za-z0-9\-._~+/]+=*`)
	jwtRegex    = regexp.MustCompile(`\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\b`)
	ibanRegex   = regexp.MustCompile(`(?i)\bIR[0-9]{24}\b`)
	panRegex    = regexp.MustCompile(`\b(?:[0-9]{4}[- ]?){3}[0-9]{4}\b`)
	phoneRegex  = regexp.MustCompile(`(?:\+98|0098|0)9[0-9]{9}\b`)
)

// NormalizeDigits converts Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII 0-9.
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

// RedactString normalizes Persian/Arabic digits first, then scrubs PII, tokens, and crypto addresses (INV-1, INV-2, INV-8).
func RedactString(s string) string {
	if s == "" {
		return s
	}
	normalized := NormalizeDigits(s)
	out := bearerRegex.ReplaceAllString(normalized, "[REDACTED_TOKEN]")
	out = jwtRegex.ReplaceAllString(out, "[REDACTED_TOKEN]")
	out = ibanRegex.ReplaceAllString(out, "[REDACTED_IBAN]")
	out = panRegex.ReplaceAllString(out, "[REDACTED_PAN]")
	out = phoneRegex.ReplaceAllString(out, "[REDACTED_PHONE]")
	out = infracrypto.RedactCryptoAddresses(out)
	// Preserve original string if nothing was redacted (avoids altering benign Persian digits).
	if out == normalized {
		return s
	}
	return out
}

// RedactAttr is an slog.ReplaceAttr function that scrubs sensitive keys and PII values.
func RedactAttr(groups []string, a slog.Attr) slog.Attr {
	keyLower := strings.ToLower(strings.TrimSpace(a.Key))
	if _, ok := sensitiveKeys[keyLower]; ok {
		return slog.String(a.Key, "[REDACTED]")
	}

	switch a.Value.Kind() {
	case slog.KindString:
		raw := a.Value.String()
		redacted := RedactString(raw)
		if redacted != raw {
			return slog.String(a.Key, redacted)
		}
	case slog.KindAny:
		switch val := a.Value.Any().(type) {
		case error:
			raw := val.Error()
			redacted := RedactString(raw)
			if redacted != raw {
				return slog.String(a.Key, redacted)
			}
		case fmt.Stringer:
			raw := val.String()
			redacted := RedactString(raw)
			if redacted != raw {
				return slog.String(a.Key, redacted)
			}
		}
	case slog.KindGroup:
		attrs := a.Value.Group()
		next := make([]slog.Attr, len(attrs))
		nextGroups := append(groups, a.Key)
		for i, sub := range attrs {
			next[i] = RedactAttr(nextGroups, sub)
		}
		return slog.Attr{Key: a.Key, Value: slog.GroupValue(next...)}
	}
	return a
}
