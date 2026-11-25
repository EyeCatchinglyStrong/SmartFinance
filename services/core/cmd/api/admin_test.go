package main

import (
	"bytes"
	"context"
	"testing"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

type stubAdminCLI struct {
	revokedEmail string
}

func (s *stubAdminCLI) Grant(_ context.Context, uid uuidv7.UUID, email string, _ []string) (*admin.GrantResult, error) {
	return &admin.GrantResult{
		UserID:          uid,
		Email:           email,
		OneTimePassword: "one-time-password-xyz",
		TOTPSeed:        []byte("12345678901234567890"),
	}, nil
}

func (s *stubAdminCLI) Revoke(_ context.Context, email string) error {
	s.revokedEmail = email
	return nil
}

func TestParseAndRunAdminCLI(t *testing.T) {
	uid := uuidv7.New()
	parsed, err := parseAdminGrantArgs([]string{"--user-id", uid.String(), "--email", "op@smartfinance.local", "--permissions", "catalog_publisher,viewer"})
	require.NoError(t, err)
	require.Equal(t, uid, parsed.UserID)
	require.Equal(t, "op@smartfinance.local", parsed.Email)
	require.Equal(t, []string{"catalog_publisher", "viewer"}, parsed.Permissions)

	var out, errBuf bytes.Buffer
	stub := &stubAdminCLI{}
	code := runAdminGrant(context.Background(), stub, parsed, &out, &errBuf)
	require.Equal(t, 0, code)
	require.Contains(t, out.String(), "one_time_password: one-time-password-xyz")
	require.Contains(t, out.String(), "otpauth://totp/")

	revEmail, err := parseAdminRevokeArgs([]string{"--email", "op@smartfinance.local"})
	require.NoError(t, err)
	out.Reset()
	code = runAdminRevoke(context.Background(), stub, revEmail, &out, &errBuf)
	require.Equal(t, 0, code)
	require.Equal(t, "op@smartfinance.local", stub.revokedEmail)
}
