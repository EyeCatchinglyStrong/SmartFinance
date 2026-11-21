package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"io"
	"strings"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	infraadmin "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/admin"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

const adminUsage = `usage:
  api admin grant  --user-id <uuid> --email <email> [--permissions catalog_publisher]
  api admin revoke --email <email>
`

type adminSeedCipher struct{ key []byte }

func (c adminSeedCipher) Encrypt(seed []byte) ([]byte, error) {
	return infraadmin.EncryptTOTPSeed(c.key, seed)
}

func (c adminSeedCipher) Decrypt(ct []byte) ([]byte, error) {
	return infraadmin.DecryptTOTPSeed(c.key, ct)
}

type adminGrantArgs struct {
	UserID      uuidv7.UUID
	Email       string
	Permissions []string
}

func parseAdminGrantArgs(args []string) (adminGrantArgs, error) {
	fs := flag.NewFlagSet("admin grant", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	uidRaw := fs.String("user-id", "", "existing admin user uuid")
	email := fs.String("email", "", "admin email address")
	perms := fs.String("permissions", "catalog_publisher", "comma-separated permissions")
	if err := fs.Parse(args); err != nil {
		return adminGrantArgs{}, err
	}
	if strings.TrimSpace(*email) == "" || !strings.Contains(*email, "@") {
		return adminGrantArgs{}, errors.New("--email must be a valid email address")
	}
	uid, err := uuidv7.Parse(strings.TrimSpace(*uidRaw))
	if err != nil {
		return adminGrantArgs{}, errors.New("--user-id must be a valid UUID")
	}
	var permList []string
	for _, p := range strings.Split(*perms, ",") {
		p = strings.TrimSpace(p)
		if p != "" {
			permList = append(permList, p)
		}
	}
	return adminGrantArgs{UserID: uid, Email: strings.TrimSpace(*email), Permissions: permList}, nil
}

func parseAdminRevokeArgs(args []string) (string, error) {
	fs := flag.NewFlagSet("admin revoke", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	email := fs.String("email", "", "admin email address")
	if err := fs.Parse(args); err != nil {
		return "", err
	}
	if strings.TrimSpace(*email) == "" || !strings.Contains(*email, "@") {
		return "", errors.New("--email must be a valid email address")
	}
	return strings.TrimSpace(*email), nil
}

type adminGranter interface {
	Grant(ctx context.Context, userID uuidv7.UUID, email string, permissions []string) (*admin.GrantResult, error)
	Revoke(ctx context.Context, email string) error
}

func runAdminGrant(ctx context.Context, svc adminGranter, parsed adminGrantArgs, stdout, stderr io.Writer) int {
	res, err := svc.Grant(ctx, parsed.UserID, parsed.Email, parsed.Permissions)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "admin grant failed: %v\n", err)
		return 1
	}
	uri := infraadmin.GenerateProvisioningURI("SmartFinance Admin", res.Email, res.TOTPSeed)
	_, _ = fmt.Fprintf(stdout, "granted admin %s (%s)\none_time_password: %s\ntotp_uri: %s\n",
		res.Email, res.UserID, res.OneTimePassword, uri)
	return 0
}

func runAdminRevoke(ctx context.Context, svc adminGranter, email string, stdout, stderr io.Writer) int {
	if err := svc.Revoke(ctx, email); err != nil {
		_, _ = fmt.Fprintf(stderr, "admin revoke failed: %v\n", err)
		return 1
	}
	_, _ = fmt.Fprintf(stdout, "revoked admin %s\n", email)
	return 0
}

func runAdminCommand(ctx context.Context, args []string, getenv func(string) string, stdout, stderr io.Writer) int {
	if len(args) == 0 {
		_, _ = fmt.Fprint(stderr, adminUsage)
		return 2
	}
	sub := args[0]
	if sub != "grant" && sub != "revoke" {
		_, _ = fmt.Fprint(stderr, adminUsage)
		return 2
	}

	var grantArgs adminGrantArgs
	var revokeEmail string
	var err error
	if sub == "grant" {
		grantArgs, err = parseAdminGrantArgs(args[1:])
	} else {
		revokeEmail, err = parseAdminRevokeArgs(args[1:])
	}
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "%v\n\n%s", err, adminUsage)
		return 2
	}

	cfg, err := bootstrap.LoadConfig()
	if err != nil || cfg.CoreDatabaseURL == "" {
		_, _ = fmt.Fprintln(stderr, "CORE_DATABASE_URL is not set")
		return 1
	}
	db, err := persistence.NewGORMDatabase(cfg.CoreDatabaseURL)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "database: %v\n", err)
		return 1
	}
	if sqlDB, derr := db.DB(); derr == nil {
		defer func() { _ = sqlDB.Close() }()
	}

	seedKey := []byte(getenv("ADMIN_TOTP_SEED_KEY"))
	if len(seedKey) == 0 {
		seedKey = []byte("dev-admin-totp-seed-key-32-bytes")
	}
	svc := admin.NewAuthService(
		postgres.NewAdminRepository(db),
		infraadmin.NewArgon2idHasher(),
		infraadmin.NewRFC6238TOTPVerifier(),
		adminSeedCipher{key: seedKey},
		nil,
		nil,
		postgres.NewAuditLogRepository(db),
		nil,
	)
	if sub == "grant" {
		return runAdminGrant(ctx, svc, grantArgs, stdout, stderr)
	}
	return runAdminRevoke(ctx, svc, revokeEmail, stdout, stderr)
}
