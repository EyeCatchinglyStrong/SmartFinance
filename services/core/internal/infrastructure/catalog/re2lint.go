// Package catalog loads and validates the parser template bundle
// (catalog/templates/*.yaml, ADR-0006, feature 006).
package catalog

import (
	"fmt"
	"regexp"
	"regexp/syntax"
	"strings"
)

// caseFlag matches an inline flag group that turns on case-insensitivity,
// such as (?i) or (?is:...).
var caseFlag = regexp.MustCompile(`\(\?[a-z]*i[a-z]*(?:-[a-z]*)?[:)]`)

// maxRepeat is the largest allowed upper bound of a {m,n} quantifier
// (research R2).
const maxRepeat = 64

// LintPattern checks that pattern is inside the subset that both the Go (RE2)
// validator and the Dart engine interpret the same way (research R2, FR-011):
//
//   - it must compile with Go's regexp (RE2 has no backreferences or lookaround);
//   - no \b or \B (word boundaries differ for Persian text), no (?s) or (?m),
//     and no (?i) in a pattern that contains non-ASCII text;
//   - ^ and $ only as the very first and very last element;
//   - {m,n} quantifiers must have an upper bound of at most 64;
//   - no quantifier directly or indirectly inside another (*, +, {m,n});
//   - named groups are written (?P<name>...), never (?<name>...).
func LintPattern(pattern string) error {
	if strings.Contains(pattern, "(?<") {
		return fmt.Errorf("use (?P<name>...) for named groups, not (?<name>...)")
	}
	if caseFlag.MatchString(pattern) && hasNonASCII(pattern) {
		return fmt.Errorf("case-insensitive matching is not allowed on non-ASCII text")
	}
	re, err := syntax.Parse(pattern, syntax.Perl)
	if err != nil {
		return fmt.Errorf("not valid RE2: %w", err)
	}
	if _, err := syntax.Compile(re.Simplify()); err != nil {
		return fmt.Errorf("not valid RE2: %w", err)
	}

	// Anchors: allowed only as the first / last element of the whole pattern.
	var first, last *syntax.Regexp
	if re.Op == syntax.OpConcat && len(re.Sub) > 0 {
		first, last = re.Sub[0], re.Sub[len(re.Sub)-1]
	} else {
		first, last = re, re
	}

	var walk func(n *syntax.Regexp, inRepeat bool) error
	walk = func(n *syntax.Regexp, inRepeat bool) error {
		switch n.Op {
		case syntax.OpWordBoundary, syntax.OpNoWordBoundary:
			return fmt.Errorf(`\b and \B are not allowed; use explicit character classes`)
		case syntax.OpBeginLine, syntax.OpEndLine:
			return fmt.Errorf("multi-line anchors (?m) are not allowed")
		case syntax.OpAnyChar:
			return fmt.Errorf("(?s) (dot matches newline) is not allowed")
		case syntax.OpBeginText:
			if n != first {
				return fmt.Errorf("^ is only allowed at the start of the pattern")
			}
		case syntax.OpEndText:
			if n != last {
				return fmt.Errorf("$ is only allowed at the end of the pattern")
			}
		}

		repeats := false
		switch n.Op {
		case syntax.OpStar, syntax.OpPlus:
			repeats = true
		case syntax.OpRepeat:
			if n.Max < 0 || n.Max > maxRepeat {
				return fmt.Errorf("quantifier {%d,%d} is not allowed: the upper bound must be at most %d", n.Min, n.Max, maxRepeat)
			}
			repeats = true
		}
		if repeats && inRepeat {
			return fmt.Errorf("nested quantifiers are not allowed")
		}

		for _, sub := range n.Sub {
			if err := walk(sub, inRepeat || repeats); err != nil {
				return err
			}
		}
		return nil
	}
	return walk(re, false)
}

func hasNonASCII(s string) bool {
	for _, r := range s {
		if r > 127 {
			return true
		}
	}
	return false
}
