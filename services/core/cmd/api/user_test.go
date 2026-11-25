package main

import (
	"bytes"
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/account"
)

// Synthetic number: not a real subscriber.
const testPhone = "+989000000001"

func TestParseUserDeleteArgs(t *testing.T) {
	cases := []struct {
		name    string
		args    []string
		want    string
		wantErr string
	}{
		{"valid", []string{"--phone", testPhone}, testPhone, ""},
		{"equals form", []string{"--phone=" + testPhone}, testPhone, ""},
		{"missing", nil, "", "E.164"},
		{"no plus sign", []string{"--phone", "989000000001"}, "", "E.164"},
		{"letters", []string{"--phone", "+98abc"}, "", "E.164"},
		{"too short", []string{"--phone", "+12345"}, "", "E.164"},
		{"too long", []string{"--phone", "+1234567890123456"}, "", "E.164"},
		{"leading zero country", []string{"--phone", "+0123456789"}, "", "E.164"},
		{"extra argument", []string{"--phone", testPhone, "now"}, "", "unexpected argument"},
		{"unknown flag", []string{"--phone", testPhone, "--force"}, "", "force"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			got, err := parseUserDeleteArgs(c.args)
			if c.wantErr == "" {
				if err != nil || got != c.want {
					t.Fatalf("got %q, %v; want %q, nil", got, err, c.want)
				}
				return
			}
			if err == nil || !strings.Contains(err.Error(), c.wantErr) {
				t.Fatalf("err = %v, want it to mention %q", err, c.wantErr)
			}
		})
	}
}

type fakeDeleter struct {
	res *account.DeleteResult
	err error
	got string
}

func (f *fakeDeleter) ByPhone(_ context.Context, phone string) (*account.DeleteResult, error) {
	f.got = phone
	return f.res, f.err
}

func TestRunUserDelete(t *testing.T) {
	t.Run("success prints ids and never the phone", func(t *testing.T) {
		f := &fakeDeleter{res: &account.DeleteResult{UserID: "u-1", EventID: "e-1"}}
		var out, errOut bytes.Buffer

		code := runUserDelete(context.Background(), f, testPhone, &out, &errOut)

		if code != 0 || f.got != testPhone {
			t.Fatalf("code=%d got=%q", code, f.got)
		}
		if !strings.Contains(out.String(), "u-1") || !strings.Contains(out.String(), "e-1") {
			t.Errorf("stdout = %q", out.String())
		}
		if strings.Contains(out.String()+errOut.String(), "9000000001") {
			t.Error("the phone number must not be printed")
		}
	})

	t.Run("unknown user", func(t *testing.T) {
		f := &fakeDeleter{err: exceptions.NewNotFoundError("user", "x")}
		var out, errOut bytes.Buffer
		if code := runUserDelete(context.Background(), f, testPhone, &out, &errOut); code != 1 {
			t.Errorf("code = %d, want 1", code)
		}
		if !strings.Contains(errOut.String(), "no active user") {
			t.Errorf("stderr = %q", errOut.String())
		}
	})

	t.Run("other error", func(t *testing.T) {
		f := &fakeDeleter{err: errors.New("db down")}
		var out, errOut bytes.Buffer
		if code := runUserDelete(context.Background(), f, testPhone, &out, &errOut); code != 1 {
			t.Errorf("code = %d, want 1", code)
		}
		if !strings.Contains(errOut.String(), "db down") {
			t.Errorf("stderr = %q", errOut.String())
		}
	})
}

func TestRunUserCommand_Usage(t *testing.T) {
	var out, errOut bytes.Buffer
	getenv := func(string) string { return "" }

	if code := runUserCommand(context.Background(), nil, getenv, &out, &errOut); code != 2 {
		t.Errorf("no subcommand: code = %d, want 2", code)
	}
	if code := runUserCommand(context.Background(), []string{"purge"}, getenv, &out, &errOut); code != 2 {
		t.Errorf("unknown subcommand: code = %d, want 2", code)
	}
	if code := runUserCommand(context.Background(), []string{"delete", "--phone", "nope"}, getenv, &out, &errOut); code != 2 {
		t.Errorf("bad phone: code = %d, want 2", code)
	}
	if !strings.Contains(errOut.String(), "usage: api user delete") {
		t.Errorf("stderr should show usage: %q", errOut.String())
	}
}

func TestRunUserCommand_MissingSecrets(t *testing.T) {
	var out, errOut bytes.Buffer
	args := []string{"delete", "--phone", testPhone}

	code := runUserCommand(context.Background(), args, func(string) string { return "" }, &out, &errOut)
	if code != 1 || !strings.Contains(errOut.String(), "PHONE_PEPPER_FILE is not set") {
		t.Errorf("code=%d stderr=%q", code, errOut.String())
	}

	errOut.Reset()
	dir := t.TempDir()
	pepper := filepath.Join(dir, "pepper")
	if err := os.WriteFile(pepper, []byte("pepper\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	env := map[string]string{"PHONE_PEPPER_FILE": pepper}
	code = runUserCommand(context.Background(), args, func(k string) string { return env[k] }, &out, &errOut)
	if code != 1 || !strings.Contains(errOut.String(), "FEEDBACK_HMAC_KEY_FILE is not set") {
		t.Errorf("code=%d stderr=%q", code, errOut.String())
	}
}

func TestReadSecretFile(t *testing.T) {
	dir := t.TempDir()
	good := filepath.Join(dir, "good")
	empty := filepath.Join(dir, "empty")
	_ = os.WriteFile(good, []byte("  s3cret\n"), 0o600)
	_ = os.WriteFile(empty, []byte(" \n"), 0o600)

	b, err := readSecretFile(good, "X")
	if err != nil || string(b) != "s3cret" {
		t.Errorf("good: %q, %v", b, err)
	}
	for name, path := range map[string]string{"unset": "", "missing": filepath.Join(dir, "none"), "empty": empty} {
		if _, err := readSecretFile(path, "X"); err == nil {
			t.Errorf("%s: want an error", name)
		}
	}
	// The error must not reveal the path or any content.
	_, err = readSecretFile(filepath.Join(dir, "none"), "X")
	if err != nil && strings.Contains(err.Error(), dir) {
		t.Errorf("error leaks the path: %v", err)
	}
}
