package crypto

import (
	"bytes"
	"context"
	"log/slog"
	"testing"

	"github.com/stretchr/testify/require"
)

func TestCryptoRedaction(t *testing.T) {
	testCases := []struct {
		name     string
		input    string
		expected string
	}{
		{
			name:     "evm address",
			input:    "request for wallet 0x52908400098527886E0F7030069857D2E4169EE7 completed",
			expected: "request for wallet [REDACTED_CRYPTO_ADDRESS] completed",
		},
		{
			name:     "btc bech32",
			input:    "syncing bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq now",
			expected: "syncing [REDACTED_CRYPTO_ADDRESS] now",
		},
		{
			name:     "btc base58 p2pkh",
			input:    "address 1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa found",
			expected: "address [REDACTED_CRYPTO_ADDRESS] found",
		},
		{
			name:     "tron address",
			input:    "wallet TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF queried",
			expected: "wallet [REDACTED_CRYPTO_ADDRESS] queried",
		},
		{
			name:     "benign text without address",
			input:    "transaction total was 1000000 Rials",
			expected: "transaction total was 1000000 Rials",
		},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			got := RedactCryptoAddresses(tc.input)
			require.Equal(t, tc.expected, got)
		})
	}
}

func TestCryptoRedactAttr_Slog(t *testing.T) {
	var buf bytes.Buffer
	handler := slog.NewJSONHandler(&buf, &slog.HandlerOptions{
		ReplaceAttr: CryptoRedactAttr,
	})
	logger := slog.New(handler)

	logger.InfoContext(context.Background(), "crypto request",
		slog.String("address", "0x52908400098527886E0F7030069857D2E4169EE7"),
		slog.String("detail", "checked TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF"),
	)

	out := buf.String()
	require.NotContains(t, out, "0x52908400098527886E0F7030069857D2E4169EE7")
	require.NotContains(t, out, "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF")
	require.Contains(t, out, "[REDACTED_CRYPTO_ADDRESS]")
}

type stringerAddr string

func (s stringerAddr) String() string { return string(s) }

func TestCryptoRedactAttr_AnyGroupAndMessage(t *testing.T) {
	var buf bytes.Buffer
	handler := slog.NewJSONHandler(&buf, &slog.HandlerOptions{
		ReplaceAttr: CryptoRedactAttr,
	})
	logger := slog.New(handler)

	const evm = "0x52908400098527886E0F7030069857D2E4169EE7"
	const tron = "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF"
	const btc = "bc1pw508d6qejxtdg4y5r3zarvary0c5xw7kw508d6qejxtdg4y5r3zarvary0c5xw7k7grplx"

	logger.ErrorContext(context.Background(), "lookup failed for "+btc,
		slog.Any("err", bytes.NewBufferString("bad addr "+evm)),
		slog.Any("stringer", stringerAddr("wallet="+tron)),
		slog.Group("nested",
			slog.String("address", evm),
			slog.String("note", "owner "+tron),
		),
	)

	out := buf.String()
	require.NotContains(t, out, evm)
	require.NotContains(t, out, tron)
	require.NotContains(t, out, btc)
	require.Contains(t, out, "[REDACTED_CRYPTO_ADDRESS]")
}
