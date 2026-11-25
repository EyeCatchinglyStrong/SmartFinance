package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"regexp"
	"strings"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/account"
)

// e164 matches a phone number in E.164 form such as +989000000001.
var e164 = regexp.MustCompile(`^\+[1-9][0-9]{7,14}$`)

const userUsage = `usage: api user delete --phone +<E.164 number>

Soft-deletes the active user with that phone number, writes a user.deleted
outbox event for the AI service, and records one audit entry.

Environment: CORE_DATABASE_URL, PHONE_PEPPER_FILE, FEEDBACK_HMAC_KEY_FILE
(paths to files that hold the secrets).
`

// phoneDeleter is what the command needs from the use case.
type phoneDeleter interface {
	ByPhone(ctx context.Context, phoneE164 string) (*account.DeleteResult, error)
}

// parseUserDeleteArgs reads the arguments after `api user delete`.
func parseUserDeleteArgs(args []string) (string, error) {
	fs := flag.NewFlagSet("user delete", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	phone := fs.String("phone", "", "phone number in E.164 form")
	if err := fs.Parse(args); err != nil {
		return "", err
	}
	if fs.NArg() != 0 {
		return "", fmt.Errorf("unexpected argument %q", fs.Arg(0))
	}
	if !e164.MatchString(*phone) {
		return "", errors.New("--phone must be an E.164 number such as +989000000001")
	}
	return *phone, nil
}

// runUserDelete performs the deletion and prints the outcome. The phone number
// is never printed. It returns the process exit code.
func runUserDelete(ctx context.Context, uc phoneDeleter, phone string, stdout, stderr io.Writer) int {
	res, err := uc.ByPhone(ctx, phone)
	if err != nil {
		var nf *exceptions.NotFoundError
		if errors.As(err, &nf) {
			_, _ = fmt.Fprintln(stderr, "no active user with that phone number")
			return 1
		}
		_, _ = fmt.Fprintf(stderr, "delete failed: %v\n", err)
		return 1
	}
	_, _ = fmt.Fprintf(stdout, "deleted user %s; user.deleted event %s queued\n", res.UserID, res.EventID)
	return 0
}

// runUserCommand handles `api user ...`. args excludes the program name and
// the word "user".
func runUserCommand(ctx context.Context, args []string, getenv func(string) string, stdout, stderr io.Writer) int {
	if len(args) == 0 || args[0] != "delete" {
		_, _ = fmt.Fprint(stderr, userUsage)
		return 2
	}
	phone, err := parseUserDeleteArgs(args[1:])
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "%v\n\n%s", err, userUsage)
		return 2
	}

	phoneKey, err := readSecretFile(getenv("PHONE_PEPPER_FILE"), "PHONE_PEPPER_FILE")
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)
		return 1
	}
	feedbackKey, err := readSecretFile(getenv("FEEDBACK_HMAC_KEY_FILE"), "FEEDBACK_HMAC_KEY_FILE")
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)
		return 1
	}

	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "configuration: %v\n", err)
		return 1
	}
	if cfg.CoreDatabaseURL == "" {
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

	uc := account.NewDeleteUseCase(persistence.NewUnitOfWork(db), account.NewHMACHasher(phoneKey), account.NewHMACHasher(feedbackKey))
	return runUserDelete(ctx, uc, phone, stdout, stderr)
}

// readSecretFile reads a secret from the file at path. name is only used in
// error messages; the content is never printed.
func readSecretFile(path, name string) ([]byte, error) {
	if path == "" {
		return nil, fmt.Errorf("%s is not set", name)
	}
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("%s: cannot read the file", name)
	}
	b = []byte(strings.TrimSpace(string(b)))
	if len(b) == 0 {
		return nil, fmt.Errorf("%s: the file is empty", name)
	}
	return b, nil
}
