package catalog

import (
	"strings"
	"testing"

	"github.com/stretchr/testify/require"
)

func TestDraftYAMLValidator(t *testing.T) {
	v := NewDraftYAMLValidator(map[string]struct{}{"groceries": {}})

	// Oversize > 2KB
	rep := v.ValidateDraftYAML(strings.Repeat("a", 2050))
	require.False(t, rep.Valid)

	// Invalid YAML
	rep = v.ValidateDraftYAML(":::[bad")
	require.False(t, rep.Valid)

	// Missing required fields + unknown taxonomy
	rep = v.ValidateDraftYAML("category_id: unknown_cat\n")
	require.False(t, rep.Valid)
	require.GreaterOrEqual(t, len(rep.Errors), 3)

	// RE2-unsafe pattern (\b not allowed)
	rep = v.ValidateDraftYAML("id: t1\nbank_id: mellat\npattern: '\\bخرید'\n")
	require.False(t, rep.Valid)

	// Failing fixture
	rep = v.ValidateDraftYAML("id: t1\nbank_id: mellat\ncategory_id: groceries\npattern: '^خرید (?P<amount>[0-9]+)$'\nfixtures:\n  - id: f1\n    input: 'فروش 100'\n    matched: true\n")
	require.False(t, rep.Valid)
	require.Equal(t, 1, rep.FixturesFailed)
	require.Equal(t, []string{"f1"}, rep.FailedFixtureIDs)

	// Valid draft + passing fixture
	rep = v.ValidateDraftYAML("id: t1\nbank_id: mellat\ncategory_id: groceries\npattern: '^خرید (?P<amount>[0-9]+)$'\nfixtures:\n  - id: f1\n    input: 'خرید 5000'\n    matched: true\n")
	require.True(t, rep.Valid)
	require.Equal(t, 1, rep.FixturesPassed)
}
