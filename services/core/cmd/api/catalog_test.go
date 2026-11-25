package main

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/catalog"
)

const (
	repoSchema   = "../../../../catalog/templates/bundle.schema.json"
	repoTaxonomy = "../../../../catalog/taxonomy/v1.yaml"
)

// Synthetic bundle: no real bank, number or name.
const testBundle = `bundle_version: 3
taxonomy_version: 1
banks:
  - bank_id: test-bank
    label_fa: بانک آزمایشی
    senders: ["TESTBANK"]
    packages: ["ir.test.bank"]
    bins: ["600000"]
templates:
  - id: test-bank.purchase.v1
    bank_id: test-bank
    channel: sms
    pattern: '(?P<direction>برداشت|واریز)\s*:?\s*(?P<amount>[\d,]+)\s*ریال(?:\s*کارت\s*(?P<card>\d{4}))?'
    fields:
      amount: {group: amount, normalize: [persian_digits, strip_separators]}
      direction: {group: direction, map: {"برداشت": debit, "واریز": credit}}
      last4: {group: card}
    type: purchase
    category_hint: food.cafe
    fixtures:
      - input: "برداشت: ۱,۲۵۰,۰۰۰ ریال کارت ۱۲۳۴"
        expect: {amount_minor: 1250000, direction: debit, last4: "1234"}
      - input: "واریز 500,000 ریال"
        expect: {amount_minor: 500000, direction: credit}
      - input: "برداشت:۷۵,۰۰۰ ریال کارت ۹۹۹۹"
        expect: {amount_minor: 75000, direction: debit, last4: "9999"}
`

// catalogFixture lays out <root>/templates and <root>/taxonomy like the repo.
func catalogFixture(t *testing.T, bundle string) string {
	t.Helper()
	root := t.TempDir()
	tpl := filepath.Join(root, "templates")
	tax := filepath.Join(root, "taxonomy")
	for _, d := range []string{tpl, tax} {
		if err := os.MkdirAll(d, 0o755); err != nil {
			t.Fatal(err)
		}
	}
	copyFile(t, repoSchema, filepath.Join(tpl, "bundle.schema.json"))
	copyFile(t, repoTaxonomy, filepath.Join(tax, "v1.yaml"))
	if err := os.WriteFile(filepath.Join(tpl, "bank.yaml"), []byte(bundle), 0o644); err != nil {
		t.Fatal(err)
	}
	return tpl
}

func copyFile(t *testing.T, from, to string) {
	t.Helper()
	b, err := os.ReadFile(from)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(to, b, 0o644); err != nil {
		t.Fatal(err)
	}
}

func writeKey(t *testing.T) (string, ed25519.PublicKey) {
	t.Helper()
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	p := filepath.Join(t.TempDir(), "catalog.key")
	if err := os.WriteFile(p, []byte(base64.StdEncoding.EncodeToString(priv.Seed())+"\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	return p, pub
}

func env(m map[string]string) func(string) string { return func(k string) string { return m[k] } }

func TestParseCatalogArgs(t *testing.T) {
	a, err := parseCatalogArgs("publish", []string{"--dry-run", "--out", "x.json", "--dir", "d"})
	if err != nil || !a.dryRun || a.out != "x.json" || a.dir != "d" {
		t.Fatalf("got %+v, %v", a, err)
	}
	if a, _ := parseCatalogArgs("validate", nil); a.dir != defaultCatalogDir {
		t.Errorf("default dir = %q", a.dir)
	}
	if _, err := parseCatalogArgs("validate", []string{"--dry-run"}); err == nil {
		t.Error("--dry-run must not be accepted by validate")
	}
	if _, err := parseCatalogArgs("publish", []string{"extra"}); err == nil {
		t.Error("extra argument must fail")
	}
}

func TestCatalogUsageErrors(t *testing.T) {
	var out, errb bytes.Buffer
	for _, args := range [][]string{nil, {"nope"}, {"validate", "--bogus"}} {
		if got := runCatalogCommand(context.Background(), args, env(nil), &out, &errb); got != 2 {
			t.Errorf("args %v: exit %d, want 2", args, got)
		}
	}
}

func TestCatalogValidate(t *testing.T) {
	dir := catalogFixture(t, testBundle)
	var out, errb bytes.Buffer
	if got := runCatalogCommand(context.Background(), []string{"validate", "--dir", dir}, env(nil), &out, &errb); got != 0 {
		t.Fatalf("exit %d: %s", got, errb.String())
	}
	if !strings.Contains(out.String(), "1 templates, 3 fixtures") {
		t.Errorf("stdout = %q", out.String())
	}
}

func TestCatalogValidateReportsFailingFixture(t *testing.T) {
	bad := strings.Replace(testBundle, "amount_minor: 500000", "amount_minor: 999", 1)
	var out, errb bytes.Buffer
	got := runCatalogCommand(context.Background(), []string{"validate", "--dir", catalogFixture(t, bad)}, env(nil), &out, &errb)
	if got != 1 || !strings.Contains(errb.String(), "fixture") {
		t.Fatalf("exit %d, stderr %q", got, errb.String())
	}
}

func TestCatalogPublishDryRunWritesVerifiableBundle(t *testing.T) {
	dir := catalogFixture(t, testBundle)
	keyFile, pub := writeKey(t)
	outFile := filepath.Join(t.TempDir(), "assets", "bundle.v1.json")
	e := env(map[string]string{"CATALOG_SIGNING_KEY_FILE": keyFile, "CATALOG_KEY_ID": "dev-1"})

	var out, errb bytes.Buffer
	args := []string{"publish", "--dry-run", "--dir", dir, "--out", outFile}
	if got := runCatalogCommand(context.Background(), args, e, &out, &errb); got != 0 {
		t.Fatalf("exit %d: %s", got, errb.String())
	}
	if !strings.Contains(out.String(), "dry run") || !strings.Contains(out.String(), "version 3") {
		t.Errorf("stdout = %q", out.String())
	}

	raw, err := os.ReadFile(outFile)
	if err != nil {
		t.Fatal(err)
	}
	var f signedBundleFile
	if err := json.Unmarshal(raw, &f); err != nil {
		t.Fatal(err)
	}
	enc := base64.RawURLEncoding
	canonical, _ := enc.DecodeString(f.Bundle)
	sig, _ := enc.DecodeString(f.Signature)
	if f.KeyID != "dev-1" || f.BundleVersion != 3 || f.TaxonomyVersion != 1 {
		t.Errorf("file = %+v", f)
	}
	if !catalog.Verify(pub, canonical, sig) {
		t.Fatal("signature does not verify over the decoded bundle bytes")
	}
	canonical[0] ^= 1
	if catalog.Verify(pub, canonical, sig) {
		t.Fatal("tampered bundle verified")
	}

	// The canonical bytes must be stable: a second run gives identical output.
	out2 := filepath.Join(t.TempDir(), "again.json")
	args2 := []string{"publish", "--dry-run", "--dir", dir, "--out", out2}
	if got := runCatalogCommand(context.Background(), args2, e, &out, &errb); got != 0 {
		t.Fatalf("second run exit %d: %s", got, errb.String())
	}
	raw2, _ := os.ReadFile(out2)
	if !bytes.Equal(raw, raw2) {
		t.Error("two runs over the same files produced different output")
	}
}

func TestCatalogPublishNeedsKeyConfig(t *testing.T) {
	dir := catalogFixture(t, testBundle)
	keyFile, _ := writeKey(t)
	cases := map[string]map[string]string{
		"no key file":  {"CATALOG_KEY_ID": "k"},
		"no key id":    {"CATALOG_SIGNING_KEY_FILE": keyFile},
		"missing file": {"CATALOG_SIGNING_KEY_FILE": filepath.Join(t.TempDir(), "nope"), "CATALOG_KEY_ID": "k"},
	}
	for name, m := range cases {
		t.Run(name, func(t *testing.T) {
			var out, errb bytes.Buffer
			got := runCatalogCommand(context.Background(), []string{"publish", "--dry-run", "--dir", dir}, env(m), &out, &errb)
			if got != 1 {
				t.Fatalf("exit %d, want 1", got)
			}
			if strings.Contains(errb.String(), keyFile) {
				t.Errorf("stderr leaks the key path: %q", errb.String())
			}
		})
	}
}
