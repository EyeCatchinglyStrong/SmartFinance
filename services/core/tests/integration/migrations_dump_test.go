//go:build integration

package integration

import (
	"strings"
	"testing"
)

func TestNormalizeDump_DropsVolatileLines(t *testing.T) {
	dump := strings.Join([]string{
		"-- PostgreSQL database dump",
		`\restrict abc123`,
		"",
		"CREATE TABLE core.devices (",
		"    id uuid NOT NULL",
		");",
		"ALTER TABLE ONLY core.devices ALTER COLUMN id SET (pg_attver=27603360);",
		"ALTER TABLE ONLY core.devices ALTER COLUMN user_id SET (pg_attver=27603360);",
		`\unrestrict abc123`,
	}, "\n")

	got := normalizeDump(dump)
	want := "CREATE TABLE core.devices (\nid uuid NOT NULL\n);"
	if got != want {
		t.Errorf("normalizeDump =\n%q\nwant\n%q", got, want)
	}

	// The same schema dumped after a rebuild has different counters but must
	// normalize to the same text.
	other := strings.ReplaceAll(dump, "27603360", "27603999")
	if normalizeDump(other) != got {
		t.Error("dumps that differ only in pg_attver values must normalize equally")
	}
}

func TestNormalizeDump_KeepsRealChanges(t *testing.T) {
	a := "CREATE TABLE core.t (\nid uuid NOT NULL\n);"
	b := "CREATE TABLE core.t (\nid text NOT NULL\n);"
	if normalizeDump(a) == normalizeDump(b) {
		t.Error("a column type change must stay visible")
	}
}

func TestDiffLines(t *testing.T) {
	a := "one\ntwo\nthree"
	b := "one\n2\nthree\nfour"
	got := diffLines(a, b)
	for _, want := range []string{"- two", "+ 2", "+ four"} {
		if !strings.Contains(got, want) {
			t.Errorf("diff %q should contain %q", got, want)
		}
	}
	if strings.Contains(got, "one") || strings.Contains(got, "three") {
		t.Errorf("unchanged lines must not appear: %q", got)
	}
	if diffLines(a, a) != "" {
		t.Error("identical input must produce no diff")
	}
}
