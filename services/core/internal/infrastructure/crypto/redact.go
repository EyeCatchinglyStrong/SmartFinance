package crypto

import (
	"fmt"
	"log/slog"
	"regexp"
)

var (
	// EVM: 0x + 40 hex chars
	evmRegex = regexp.MustCompile(`(?i)\b0x[0-9a-f]{40}\b`)
	// Bitcoin Bech32/Bech32m: bc1 + 25-87 chars (BIP-173 max 90 chars total)
	btcBech32Regex = regexp.MustCompile(`\bbc1[ac-hj-np-z02-9]{25,87}\b`)
	// Bitcoin Base58: starts with 1 or 3, 26-35 base58 chars
	btcBase58Regex = regexp.MustCompile(`\b[13][1-9A-HJ-NP-Za-km-z]{25,34}\b`)
	// Tron: starts with T, 34 base58 chars
	tronRegex = regexp.MustCompile(`\bT[1-9A-HJ-NP-Za-km-z]{33}\b`)
)

// RedactCryptoAddresses replaces any public blockchain addresses found in string with [REDACTED_CRYPTO_ADDRESS].
func RedactCryptoAddresses(s string) string {
	s = evmRegex.ReplaceAllString(s, "[REDACTED_CRYPTO_ADDRESS]")
	s = btcBech32Regex.ReplaceAllString(s, "[REDACTED_CRYPTO_ADDRESS]")
	s = btcBase58Regex.ReplaceAllString(s, "[REDACTED_CRYPTO_ADDRESS]")
	s = tronRegex.ReplaceAllString(s, "[REDACTED_CRYPTO_ADDRESS]")
	return s
}

// CryptoRedactAttr is an slog.ReplaceAttr function that scrubs crypto addresses from logs per INV-8.
func CryptoRedactAttr(groups []string, a slog.Attr) slog.Attr {
	if a.Key == "address" || a.Key == "wallet_address" || a.Key == "crypto_address" {
		return slog.String(a.Key, "[REDACTED_CRYPTO_ADDRESS]")
	}
	if a.Key == slog.MessageKey {
		str := a.Value.String()
		redacted := RedactCryptoAddresses(str)
		if redacted != str {
			return slog.String(a.Key, redacted)
		}
		return a
	}

	switch a.Value.Kind() {
	case slog.KindString:
		str := a.Value.String()
		redacted := RedactCryptoAddresses(str)
		if redacted != str {
			return slog.String(a.Key, redacted)
		}
	case slog.KindAny:
		switch val := a.Value.Any().(type) {
		case error:
			str := val.Error()
			redacted := RedactCryptoAddresses(str)
			if redacted != str {
				return slog.String(a.Key, redacted)
			}
		case fmt.Stringer:
			str := val.String()
			redacted := RedactCryptoAddresses(str)
			if redacted != str {
				return slog.String(a.Key, redacted)
			}
		}
	case slog.KindGroup:
		attrs := a.Value.Group()
		redactedAttrs := make([]slog.Attr, len(attrs))
		nextGroups := append(groups, a.Key)
		for i, sub := range attrs {
			redactedAttrs[i] = CryptoRedactAttr(nextGroups, sub)
		}
		return slog.Attr{Key: a.Key, Value: slog.GroupValue(redactedAttrs...)}
	}
	return a
}
