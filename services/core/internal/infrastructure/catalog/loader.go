package catalog

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strings"

	"github.com/santhosh-tekuri/jsonschema/v6"
	"gopkg.in/yaml.v3"
)

const schemaURL = "https://smartfinance.ir/schemas/template-bundle.v1.json"

// Bundle is the parser template bundle (catalog/templates/bundle.schema.json).
type Bundle struct {
	BundleVersion   int        `json:"bundle_version"`
	TaxonomyVersion int        `json:"taxonomy_version"`
	Banks           []Bank     `json:"banks"`
	Templates       []Template `json:"templates"`
	Ignore          []Ignore   `json:"ignore,omitempty"`
	NameMarkers     []string   `json:"name_markers,omitempty"`
}

// Bank is an allow-listed sender with its app packages and card BINs.
type Bank struct {
	BankID   string   `json:"bank_id"`
	LabelFA  string   `json:"label_fa"`
	Senders  []string `json:"senders"`
	Packages []string `json:"packages"`
	Bins     []string `json:"bins"`
}

// Template parses one message layout.
type Template struct {
	ID           string           `json:"id"`
	BankID       string           `json:"bank_id"`
	Channel      string           `json:"channel"`
	Priority     int              `json:"priority,omitempty"`
	Pattern      string           `json:"pattern"`
	Fields       map[string]Field `json:"fields"`
	Unit         string           `json:"unit,omitempty"`
	Type         string           `json:"type"`
	CategoryHint string           `json:"category_hint,omitempty"`
	Fixtures     []Fixture        `json:"fixtures"`
}

// Field maps a named regexp group to a value.
type Field struct {
	Group     string            `json:"group"`
	Normalize []string          `json:"normalize,omitempty"`
	Map       map[string]string `json:"map,omitempty"`
}

// Fixture is a synthetic message and the values a template must extract.
type Fixture struct {
	Sender     string `json:"sender,omitempty"`
	Input      string `json:"input"`
	ReceivedAt string `json:"received_at,omitempty"`
	Expect     Expect `json:"expect"`
}

// Expect lists the values a fixture requires. Fields left nil or empty are not
// compared.
type Expect struct {
	AmountMinor      int64  `json:"amount_minor"`
	Direction        string `json:"direction"`
	Type             string `json:"type,omitempty"`
	Last4            string `json:"last4,omitempty"`
	MerchantText     string `json:"merchant_text,omitempty"`
	CounterpartyName string `json:"counterparty_name,omitempty"`
	OccurredAt       string `json:"occurred_at,omitempty"`
	BalanceAfter     *int64 `json:"balance_after_minor,omitempty"`
	ReferenceCode    string `json:"reference_code,omitempty"`
}

// Ignore drops messages (ads, OTP). PurgeBody marks bodies to erase at once.
type Ignore struct {
	ID        string `json:"id"`
	BankID    string `json:"bank_id,omitempty"`
	Pattern   string `json:"pattern"`
	PurgeBody bool   `json:"purge_body"`
}

// Options says where the catalog lives. Zero values take the defaults:
// <Dir>/bundle.schema.json and <Dir>/../taxonomy/v1.yaml.
type Options struct {
	Dir          string
	SchemaPath   string
	TaxonomyPath string
}

// Load reads every *.yaml file in opts.Dir, merges them into one bundle,
// validates it and returns it. Validation checks, in order: the JSON Schema;
// then, collecting every problem, bank references, unique IDs, that each
// pattern passes LintPattern and compiles, that every field group exists in
// its pattern, and that each category_hint is in the taxonomy. Fixtures are
// not run here; use RunFixtures.
//
// Merge rules: banks, templates, ignore and name_markers are concatenated in
// file-name order; bundle_version and taxonomy_version may appear in any file
// but must not disagree.
func Load(opts Options) (*Bundle, error) {
	if opts.Dir == "" {
		return nil, errors.New("catalog: Dir is required")
	}
	if opts.SchemaPath == "" {
		opts.SchemaPath = filepath.Join(opts.Dir, "bundle.schema.json")
	}
	if opts.TaxonomyPath == "" {
		opts.TaxonomyPath = filepath.Join(opts.Dir, "..", "taxonomy", "v1.yaml")
	}

	merged, err := mergeDir(opts.Dir)
	if err != nil {
		return nil, err
	}
	raw, err := json.Marshal(merged)
	if err != nil {
		return nil, fmt.Errorf("catalog: convert to JSON: %w", err)
	}
	if err := validateSchema(opts.SchemaPath, raw); err != nil {
		return nil, err
	}

	var b Bundle
	if err := json.Unmarshal(raw, &b); err != nil {
		return nil, fmt.Errorf("catalog: decode bundle: %w", err)
	}

	tax, err := LoadTaxonomy(opts.TaxonomyPath)
	if err != nil {
		return nil, err
	}
	if err := checkBundle(&b, tax); err != nil {
		return nil, err
	}
	return &b, nil
}

// Taxonomy is the set of category IDs and its version.
type Taxonomy struct {
	Version int
	IDs     map[string]bool
}

// LoadTaxonomy reads catalog/taxonomy/v1.yaml and collects root and leaf IDs.
func LoadTaxonomy(path string) (*Taxonomy, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("catalog: read taxonomy: %w", err)
	}
	var doc struct {
		Version int `yaml:"taxonomy_version"`
		Roots   []struct {
			ID     string `yaml:"id"`
			Leaves []struct {
				ID string `yaml:"id"`
			} `yaml:"leaves"`
		} `yaml:"roots"`
	}
	if err := yaml.Unmarshal(data, &doc); err != nil {
		return nil, fmt.Errorf("catalog: parse taxonomy %s: %w", path, err)
	}
	t := &Taxonomy{Version: doc.Version, IDs: map[string]bool{}}
	for _, r := range doc.Roots {
		t.IDs[r.ID] = true
		for _, l := range r.Leaves {
			t.IDs[l.ID] = true
		}
	}
	if len(t.IDs) == 0 {
		return nil, fmt.Errorf("catalog: taxonomy %s has no categories", path)
	}
	return t, nil
}

var listKeys = []string{"banks", "templates", "ignore", "name_markers"}

func mergeDir(dir string) (map[string]any, error) {
	files, err := filepath.Glob(filepath.Join(dir, "*.yaml"))
	if err != nil {
		return nil, err
	}
	sort.Strings(files)
	if len(files) == 0 {
		return nil, fmt.Errorf("catalog: no *.yaml files in %s", dir)
	}

	merged := map[string]any{}
	for _, f := range files {
		data, err := os.ReadFile(f)
		if err != nil {
			return nil, fmt.Errorf("catalog: read %s: %w", f, err)
		}
		var doc map[string]any
		if err := yaml.Unmarshal(data, &doc); err != nil {
			return nil, fmt.Errorf("catalog: parse %s: %w", f, err)
		}
		for k, v := range doc {
			if slices.Contains(listKeys, k) {
				list, ok := v.([]any)
				if !ok && v != nil {
					return nil, fmt.Errorf("catalog: %s: %q must be a list", f, k)
				}
				prev, _ := merged[k].([]any)
				merged[k] = append(prev, list...)
				continue
			}
			if old, seen := merged[k]; seen && fmt.Sprint(old) != fmt.Sprint(v) {
				return nil, fmt.Errorf("catalog: %s: %q is %v but an earlier file set %v", f, k, v, old)
			}
			merged[k] = v
		}
	}
	return merged, nil
}

func validateSchema(schemaPath string, instanceJSON []byte) error {
	schemaBytes, err := os.ReadFile(schemaPath)
	if err != nil {
		return fmt.Errorf("catalog: read schema: %w", err)
	}
	schemaDoc, err := jsonschema.UnmarshalJSON(bytes.NewReader(schemaBytes))
	if err != nil {
		return fmt.Errorf("catalog: parse schema: %w", err)
	}
	c := jsonschema.NewCompiler()
	if err := c.AddResource(schemaURL, schemaDoc); err != nil {
		return fmt.Errorf("catalog: load schema: %w", err)
	}
	sch, err := c.Compile(schemaURL)
	if err != nil {
		return fmt.Errorf("catalog: compile schema: %w", err)
	}
	inst, err := jsonschema.UnmarshalJSON(bytes.NewReader(instanceJSON))
	if err != nil {
		return fmt.Errorf("catalog: parse bundle: %w", err)
	}
	if err := sch.Validate(inst); err != nil {
		return fmt.Errorf("catalog: bundle does not match bundle.schema.json: %w", err)
	}
	return nil
}

// checkBundle runs the checks the schema cannot express.
func checkBundle(b *Bundle, tax *Taxonomy) error {
	var errs []error
	add := func(format string, args ...any) { errs = append(errs, fmt.Errorf(format, args...)) }

	if b.TaxonomyVersion != tax.Version {
		add("taxonomy_version is %d but catalog/taxonomy is version %d", b.TaxonomyVersion, tax.Version)
	}

	banks := map[string]bool{}
	for _, bk := range b.Banks {
		if banks[bk.BankID] {
			add("bank %q is defined more than once", bk.BankID)
		}
		banks[bk.BankID] = true
	}

	seen := map[string]bool{}
	for _, t := range b.Templates {
		if seen[t.ID] {
			add("template %q is defined more than once", t.ID)
		}
		seen[t.ID] = true
		if !banks[t.BankID] {
			add("template %q: unknown bank_id %q", t.ID, t.BankID)
		}
		if !strings.HasPrefix(t.ID, t.BankID+".") {
			add("template %q: id must start with its bank_id %q", t.ID, t.BankID)
		}
		if t.CategoryHint != "" && !tax.IDs[t.CategoryHint] {
			add("template %q: category_hint %q is not in the taxonomy", t.ID, t.CategoryHint)
		}
		re, err := CompilePattern(t.Pattern)
		if err != nil {
			add("template %q: pattern: %v", t.ID, err)
			continue
		}
		groups := re.SubexpNames()
		for name, f := range t.Fields {
			if !slices.Contains(groups, f.Group) {
				add("template %q: field %q uses group %q, which is not in the pattern", t.ID, name, f.Group)
			}
		}
	}

	ignoreSeen := map[string]bool{}
	for _, ig := range b.Ignore {
		if ignoreSeen[ig.ID] {
			add("ignore rule %q is defined more than once", ig.ID)
		}
		ignoreSeen[ig.ID] = true
		if ig.BankID != "" && !banks[ig.BankID] {
			add("ignore rule %q: unknown bank_id %q", ig.ID, ig.BankID)
		}
		if _, err := CompilePattern(ig.Pattern); err != nil {
			add("ignore rule %q: pattern: %v", ig.ID, err)
		}
	}
	return errors.Join(errs...)
}

// CompilePattern lints pattern and compiles it with Go's regexp. Patterns run
// against messages whose digits were already converted to ASCII.
func CompilePattern(pattern string) (*regexp.Regexp, error) {
	if err := LintPattern(pattern); err != nil {
		return nil, err
	}
	re, err := regexp.Compile(pattern)
	if err != nil {
		return nil, err
	}
	return re, nil
}
