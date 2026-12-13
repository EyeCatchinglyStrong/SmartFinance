package logger_test

import (
	"bytes"
	"context"
	"encoding/json"
	"log/slog"
	"testing"

	"github.com/stretchr/testify/require"

	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/logger"
)

func TestLoggerStructuredFieldsAndCorrelation(t *testing.T) {
	var buf bytes.Buffer
	log := logger.New(&buf, "core-api", "staging", slog.LevelInfo)

	ctx := aigrpc.WithRequestID(context.Background(), "req-abc-12345678")
	ctx = logger.WithTraceID(ctx, "4bf92f3577b34da6a3ce929d0e0e4736")
	log.InfoContext(ctx, "request completed", "status", 200)

	var entry map[string]any
	require.NoError(t, json.Unmarshal(buf.Bytes(), &entry))
	require.NotEmpty(t, entry["time"])
	require.Equal(t, "INFO", entry["level"])
	require.Equal(t, "core-api", entry["service"])
	require.Equal(t, "staging", entry["env"])
	require.Equal(t, "request completed", entry["msg"])
	require.Equal(t, "req-abc-12345678", entry["request_id"])
	require.Equal(t, "4bf92f3577b34da6a3ce929d0e0e4736", entry["trace_id"])
}

func TestLoggerRedactsPIIAndSecrets(t *testing.T) {
	cases := []struct {
		name         string
		msg          string
		attrs        []any
		mustNotExist []string
		mustContain  []string
	}{
		{
			name:         "Iranian mobile Latin and Persian digits",
			msg:          "otp sent to 09123456789 and ۰۹۱۲۳۴۵۶۷۸۹ and +989351112233",
			mustNotExist: []string{"09123456789", "۰۹۱۲۳۴۵۶۷۸۹", "+989351112233"},
			mustContain:  []string{"[REDACTED_PHONE]"},
		},
		{
			name:         "16-digit card PAN Latin and Persian digits",
			msg:          "card 6037-9911-2233-4455 and ۶۱۰۴۳۳۷۸۹۰۱۲۳۴۵۶",
			mustNotExist: []string{"6037-9911-2233-4455", "۶۱۰۴۳۳۷۸۹۰۱۲۳۴۵۶"},
			mustContain:  []string{"[REDACTED_PAN]"},
		},
		{
			name:         "Iranian Sheba IBAN",
			msg:          "iban IR120560081680001234567890",
			mustNotExist: []string{"IR120560081680001234567890"},
			mustContain:  []string{"[REDACTED_IBAN]"},
		},
		{
			name:         "Bearer and JWT tokens",
			msg:          "header Bearer secret_tok_999 and eyJhbGciOiJFZERTQSJ9.eyJzdWIiOiIxMjM0NTY3OCJ9.signature12345",
			mustNotExist: []string{"secret_tok_999", "eyJhbGciOiJFZERTQSJ9"},
			mustContain:  []string{"[REDACTED_TOKEN]"},
		},
		{
			name:         "Sensitive attribute keys",
			msg:          "auth check",
			attrs:        []any{"authorization", "Bearer abc", "cookie", "sf_admin_refresh=xyz", "raw_sms", "برداشت 500000 ریال"},
			mustNotExist: []string{"Bearer abc", "sf_admin_refresh=xyz", "برداشت 500000 ریال"},
			mustContain:  []string{"[REDACTED]"},
		},
		{
			name:         "Crypto addresses scrubbed",
			msg:          "wallet 0x742d35Cc6634C0532925a3b844Bc454e4438f44e",
			mustNotExist: []string{"0x742d35Cc6634C0532925a3b844Bc454e4438f44e"},
			mustContain:  []string{"[REDACTED_CRYPTO_ADDRESS]"},
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			var buf bytes.Buffer
			log := logger.New(&buf, "core-api", "local", slog.LevelInfo)
			log.Info(tc.msg, tc.attrs...)
			out := buf.String()
			for _, forbidden := range tc.mustNotExist {
				require.NotContains(t, out, forbidden)
			}
			for _, expected := range tc.mustContain {
				require.Contains(t, out, expected)
			}
		})
	}
}
