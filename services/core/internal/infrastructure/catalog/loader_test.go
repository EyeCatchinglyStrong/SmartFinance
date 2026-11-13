package catalog

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// Paths from this package to the repository's catalog.
const (
	repoSchema   = "../../../../../catalog/templates/bundle.schema.json"
	repoTaxonomy = "../../../../../catalog/taxonomy/v1.yaml"
)

// goodBundle is a synthetic bundle in the real schema's shape. Values are
// synthetic: no real bank, number or name (FR-040).
const goodBundle = `bundle_version: 1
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
    pattern: '(?P<direction>برداشت|واریز)\s*:?\s*(?P<amount>[\d,]+)\s*ریال(?:\s*کارت\s*(?P<last4>\d{4}))?'
    fields:
      amount: {group: amount, normalize: [persian_digits, strip_separators]}
      direction: {group: direction, map: {"برداشت": debit, "واریز": credit}}
      last4: {group: last4}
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

func writeCatalog(t *testing.T, files map[string]string) Options {
	t.Helper()
	root := t.TempDir()
	dir := filepath.Join(root, "templates")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	for name, content := range files {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(content), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	return Options{Dir: dir, SchemaPath: repoSchema, TaxonomyPath: repoTaxonomy}
}

func loadOne(t *testing.T, yaml string) (*Bundle, error) {
	t.Helper()
	return Load(writeCatalog(t, map[string]string{"bank.yaml": yaml}))
}

func TestLoad_ValidBundle(t *testing.T) {
	b, err := loadOne(t, goodBundle)
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	if b.BundleVersion != 1 || len(b.Banks) != 1 || len(b.Templates) != 1 {
		t.Fatalf("unexpected bundle: %+v", b)
	}
	if got := b.Templates[0].Fields["direction"].Map["برداشت"]; got != "debit" {
		t.Errorf("direction map = %q, want debit", got)
	}
	if errs := RunFixtures(b); len(errs) != 0 {
		t.Errorf("RunFixtures: %v", errs)
	}
}

func TestLoad_Rejects(t *testing.T) {
	cases := []struct {
		name   string
		mutate func(string) string
		want   string
	}{
		{"fewer than 3 fixtures", func(s string) string {
			i := strings.LastIndex(s, "      - input:")
			return s[:i]
		}, "bundle.schema.json"},
		{"unknown top-level key", func(s string) string { return s + "surprise: 1\n" }, "bundle.schema.json"},
		{"word boundary in pattern", func(s string) string {
			return strings.Replace(s, `(?P<direction>برداشت`, `\b(?P<direction>برداشت`, 1)
		}, `\b`},
		{"nested quantifier", func(s string) string {
			return strings.Replace(s, `[\d,]+)`, `(?:\d+)+)`, 1)
		}, "nested"},
		{"unknown category_hint", func(s string) string {
			return strings.Replace(s, "food.cafe", "food.nope", 1)
		}, "category_hint"},
		{"unknown bank", func(s string) string {
			return strings.Replace(s, "    bank_id: test-bank\n    channel", "    bank_id: other-bank\n    channel", 1)
		}, "unknown bank_id"},
		{"field group not in pattern", func(s string) string {
			return strings.Replace(s, "last4: {group: last4}", "last4: {group: card}", 1)
		}, "not in the pattern"},
		{"taxonomy version mismatch", func(s string) string {
			return strings.Replace(s, "taxonomy_version: 1", "taxonomy_version: 2", 1)
		}, "taxonomy_version"},
		{"id not under bank", func(s string) string {
			return strings.Replace(s, "id: test-bank.purchase.v1", "id: elsewhere.purchase.v1", 1)
		}, "must start with its bank_id"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			_, err := loadOne(t, c.mutate(goodBundle))
			if err == nil {
				t.Fatal("Load = nil, want an error")
			}
			if !strings.Contains(err.Error(), c.want) {
				t.Errorf("error %q should mention %q", err, c.want)
			}
		})
	}
}

func TestLoad_MergesFilesInNameOrder(t *testing.T) {
	banks := `bundle_version: 1
taxonomy_version: 1
banks:
  - bank_id: test-bank
    label_fa: بانک آزمایشی
    senders: ["TESTBANK"]
    packages: []
    bins: []
name_markers: ["به نام"]
`
	i := strings.Index(goodBundle, "templates:")
	templates := "taxonomy_version: 1\n" + goodBundle[i:] + "name_markers: [\"از طرف\"]\n"

	b, err := Load(writeCatalog(t, map[string]string{"banks.yaml": banks, "test-bank.yaml": templates}))
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	if len(b.Banks) != 1 || len(b.Templates) != 1 {
		t.Errorf("banks=%d templates=%d, want 1 and 1", len(b.Banks), len(b.Templates))
	}
	if len(b.NameMarkers) != 2 || b.NameMarkers[0] != "به نام" || b.NameMarkers[1] != "از طرف" {
		t.Errorf("name_markers = %v, want both in file-name order", b.NameMarkers)
	}
}

func TestLoad_ConflictingScalarsAcrossFiles(t *testing.T) {
	a := "bundle_version: 1\ntaxonomy_version: 1\n"
	b := "bundle_version: 2\n"
	_, err := Load(writeCatalog(t, map[string]string{"a.yaml": a, "b.yaml": b}))
	if err == nil || !strings.Contains(err.Error(), "bundle_version") {
		t.Fatalf("err = %v, want a bundle_version conflict", err)
	}
}

func TestLoad_ReportsEveryProblem(t *testing.T) {
	bad := strings.Replace(goodBundle, "food.cafe", "food.nope", 1)
	bad = strings.Replace(bad, "last4: {group: last4}", "last4: {group: card}", 1)
	_, err := loadOne(t, bad)
	if err == nil {
		t.Fatal("want an error")
	}
	for _, want := range []string{"category_hint", "not in the pattern"} {
		if !strings.Contains(err.Error(), want) {
			t.Errorf("error should report %q too:\n%v", want, err)
		}
	}
}

func TestLoad_EmptyDir(t *testing.T) {
	if _, err := Load(writeCatalog(t, nil)); err == nil {
		t.Error("an empty catalog directory must be an error")
	}
	if _, err := Load(Options{}); err == nil {
		t.Error("missing Dir must be an error")
	}
}

func TestLoadTaxonomy_RealFile(t *testing.T) {
	tax, err := LoadTaxonomy(repoTaxonomy)
	if err != nil {
		t.Fatalf("LoadTaxonomy: %v", err)
	}
	if tax.Version != 1 {
		t.Errorf("version = %d, want 1", tax.Version)
	}
	for _, id := range []string{"food", "food.cafe", "income.salary"} {
		if !tax.IDs[id] {
			t.Errorf("taxonomy should contain %q", id)
		}
	}
	if tax.IDs["food.nope"] {
		t.Error("unexpected id food.nope")
	}
}

func TestRunFixtures_Failures(t *testing.T) {
	cases := []struct {
		name   string
		mutate func(string) string
		want   string
	}{
		{"wrong amount", func(s string) string {
			return strings.Replace(s, "amount_minor: 500000", "amount_minor: 600000", 1)
		}, "amount_minor = 500000, want 600000"},
		{"wrong direction", func(s string) string {
			return strings.Replace(s, "{amount_minor: 500000, direction: credit}", "{amount_minor: 500000, direction: debit}", 1)
		}, `direction = "credit", want "debit"`},
		{"wrong last4", func(s string) string {
			return strings.Replace(s, `last4: "1234"`, `last4: "4321"`, 1)
		}, "last4"},
		{"pattern does not match", func(s string) string {
			return strings.Replace(s, `input: "واریز 500,000 ریال"`, `input: "something else"`, 1)
		}, "does not match"},
		{"unmapped direction word", func(s string) string {
			return strings.Replace(s, `{"برداشت": debit, "واریز": credit}`, `{"برداشت": debit}`, 1)
		}, "not in the field's map"},
		{"occurred_at needs jalali_date", func(s string) string {
			return strings.Replace(s, `expect: {amount_minor: 500000, direction: credit}`, `expect: {amount_minor: 500000, direction: credit, occurred_at: "2025-01-01T00:00:00Z"}`, 1)
		}, ErrUnsupportedNormalizer.Error()},
		{"merchant_text needs merchant_clean", func(s string) string {
			return strings.Replace(s, `expect: {amount_minor: 500000, direction: credit}`, `expect: {amount_minor: 500000, direction: credit, merchant_text: "x"}`, 1)
		}, ErrUnsupportedNormalizer.Error()},
		{"wrong type", func(s string) string {
			return strings.Replace(s, `expect: {amount_minor: 500000, direction: credit}`, `expect: {amount_minor: 500000, direction: credit, type: atm}`, 1)
		}, "type"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			b, err := loadOne(t, c.mutate(goodBundle))
			if err != nil {
				t.Fatalf("Load: %v", err)
			}
			errs := RunFixtures(b)
			if len(errs) != 1 {
				t.Fatalf("RunFixtures returned %d errors, want exactly 1 (the other fixtures are fine): %v", len(errs), errs)
			}
			if !strings.Contains(errs[0].Error(), c.want) {
				t.Errorf("error %q should mention %q", errs[0], c.want)
			}
		})
	}
}

func TestRunFixtures_UnsupportedNormalizerIsDetectable(t *testing.T) {
	bad := strings.Replace(goodBundle, "normalize: [persian_digits, strip_separators]", "normalize: [persian_digits, merchant_clean]", 1)
	b, err := loadOne(t, bad)
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	errs := RunFixtures(b)
	if len(errs) == 0 {
		t.Fatal("want failures")
	}
	for _, e := range errs {
		if !errors.Is(e, ErrUnsupportedNormalizer) {
			t.Errorf("error %v should wrap ErrUnsupportedNormalizer", e)
		}
	}
}

func TestApplyField_Normalizers(t *testing.T) {
	cases := []struct {
		name string
		f    Field
		in   string
		want string
	}{
		{"persian digits", Field{Normalize: []string{"persian_digits"}}, "۱۲۳٤٥", "12345"},
		{"strip separators", Field{Normalize: []string{"strip_separators"}}, "1,250 ٬000،5", "12500005"},
		{"toman to rial", Field{Normalize: []string{"strip_separators", "toman_to_rial"}}, "1,250", "12500"},
		{"trim", Field{Normalize: []string{"trim"}}, "  ab \n", "ab"},
		{"map", Field{Map: map[string]string{"x": "debit"}}, "x", "debit"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			got, err := applyField(c.f, c.in)
			if err != nil || got != c.want {
				t.Errorf("applyField = %q, %v; want %q", got, err, c.want)
			}
		})
	}
	if _, err := applyField(Field{Normalize: []string{"toman_to_rial"}}, "abc"); err == nil {
		t.Error("toman_to_rial on text must fail")
	}
	if _, err := applyField(Field{Normalize: []string{"toman_to_rial"}}, "999999999999999999"); err == nil {
		t.Error("toman_to_rial must report overflow")
	}
	if _, err := applyField(Field{Normalize: []string{"shout"}}, "a"); err == nil {
		t.Error("unknown normalizer must fail")
	}
}
