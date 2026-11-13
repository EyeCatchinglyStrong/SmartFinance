package catalog

import (
	"strings"
	"testing"
)

func TestLintPattern_Allowed(t *testing.T) {
	for name, p := range map[string]string{
		"literal and class":       `(?P<direction>برداشت|واریز)\s*:?\s*(?P<amount>[\d,]+)\s*ریال`,
		"anchors at the ends":     `^(?P<a>\d+)\s+ریال$`,
		"only start anchor":       `^مبلغ (?P<a>\d+)`,
		"only end anchor":         `(?P<a>\d+) ریال$`,
		"bounded repeat":          `\d{1,16}`,
		"max repeat":              `x{0,64}`,
		"lazy quantifiers":        `(?P<m>.+?)\s*(?P<n>.*?)ریال`,
		"quest inside plus":       `(?:\d,?)+`,
		"ascii case folding":      `(?i)balance`,
		"non-capturing alternate": `(?:a|b)c`,
	} {
		t.Run(name, func(t *testing.T) {
			if err := LintPattern(p); err != nil {
				t.Errorf("LintPattern(%q) = %v, want nil", p, err)
			}
		})
	}
}

func TestLintPattern_Rejected(t *testing.T) {
	cases := []struct {
		name, pattern, want string
	}{
		{"backreference", `(a)\1`, "not valid RE2"},
		{"lookahead", `a(?=b)`, "not valid RE2"},
		{"lookbehind", `(?<=a)b`, "named groups"},
		{"angle-bracket named group", `(?<x>a)`, "named groups"},
		{"word boundary", `\bریال\b`, `\b`},
		{"not word boundary", `a\Bb`, `\b`},
		{"multi-line flag", `(?m)^a$`, "multi-line"},
		{"dot-all flag", `(?s)a.b`, "(?s)"},
		{"fold persian literal", `(?i)ریال`, "non-ASCII"},
		{"fold persian class", `(?i)[آ-ی]`, "non-ASCII"},
		{"caret in the middle", `a^b`, "^ is only"},
		{"dollar in the middle", `a$b`, "$ is only"},
		{"unbounded repeat", `a{2,}`, "upper bound"},
		{"repeat too large", `a{1,65}`, "upper bound"},
		{"nested star", `(a+)+`, "nested"},
		{"nested star in group", `(?:(?:ab)*c)*`, "nested"},
		{"star in bounded repeat", `(?:a*b){1,3}`, "nested"},
		{"unbalanced paren", `(a`, "not valid RE2"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			err := LintPattern(c.pattern)
			if err == nil {
				t.Fatalf("LintPattern(%q) = nil, want an error", c.pattern)
			}
			if !strings.Contains(err.Error(), c.want) {
				t.Errorf("LintPattern(%q) = %q, want it to mention %q", c.pattern, err, c.want)
			}
		})
	}
}
