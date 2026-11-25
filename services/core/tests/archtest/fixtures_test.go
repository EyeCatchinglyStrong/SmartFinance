package archtest_test

import (
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/tests/archtest"
)

// TestSeededBadFixtures loads the seeded bad fixtures under testdata and asserts that
// each architectural rule reports the intended violation by package and identifier (SC-005).
func TestSeededBadFixtures(t *testing.T) {
	root := archtest.FindModuleRoot()
	pkgs, err := archtest.LoadPackages(root,
		"./tests/archtest/testdata/domain_gin",
		"./tests/archtest/testdata/usecase_gorm",
		"./tests/archtest/testdata/entity_float",
	)
	if err != nil {
		t.Fatalf("failed to load testdata fixture packages: %v", err)
	}
	if len(pkgs) == 0 {
		t.Fatal("no fixture packages found under testdata")
	}

	t.Run("domain_importing_gin", func(t *testing.T) {
		violations := archtest.CheckImportViolations(pkgs, archtest.DefaultImportRules)
		found := false
		for _, v := range violations {
			if strings.Contains(v.Package, "domain_gin") && strings.Contains(v.Identifier, "gin") {
				found = true
				if v.Rule != "domain" {
					t.Errorf("expected rule 'domain', got %q", v.Rule)
				}
				break
			}
		}
		if !found {
			t.Errorf("expected domain rule violation for package domain_gin importing gin, got: %+v", violations)
		}
	})

	t.Run("usecase_importing_gorm", func(t *testing.T) {
		violations := archtest.CheckImportViolations(pkgs, archtest.DefaultImportRules)
		found := false
		for _, v := range violations {
			if strings.Contains(v.Package, "usecase_gorm") && strings.Contains(v.Identifier, "gorm") {
				found = true
				if v.Rule != "usecase" {
					t.Errorf("expected rule 'usecase', got %q", v.Rule)
				}
				break
			}
		}
		if !found {
			t.Errorf("expected usecase rule violation for package usecase_gorm importing gorm, got: %+v", violations)
		}
	})

	t.Run("entity_with_amount_float64", func(t *testing.T) {
		violations := archtest.CheckFloatMoneyViolations(pkgs)
		found := false
		for _, v := range violations {
			if strings.Contains(v.Package, "entity_float") && v.Identifier == "Amount" {
				found = true
				if v.Rule != "no-float-money" {
					t.Errorf("expected rule 'no-float-money', got %q", v.Rule)
				}
				break
			}
		}
		if !found {
			t.Errorf("expected float money violation for entity_float Amount, got: %+v", violations)
		}
	})
}
