package catalog

import (
	"fmt"
	"regexp"
	"strings"

	"gopkg.in/yaml.v3"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

// DraftYAMLValidator validates a single template YAML draft using 006's RE2 linter and fixture checks.
type DraftYAMLValidator struct {
	AllowedTaxonomy map[string]struct{}
}

func NewDraftYAMLValidator(allowedTaxonomy map[string]struct{}) *DraftYAMLValidator {
	return &DraftYAMLValidator{AllowedTaxonomy: allowedTaxonomy}
}

type draftYAMLDoc struct {
	ID         string `yaml:"id"`
	BankID     string `yaml:"bank_id"`
	Pattern    string `yaml:"pattern"`
	CategoryID string `yaml:"category_id"`
	Fixtures   []struct {
		ID      string `yaml:"id"`
		Input   string `yaml:"input"`
		Matched *bool  `yaml:"matched"`
	} `yaml:"fixtures"`
}

func (v *DraftYAMLValidator) ValidateDraftYAML(rawYAML string) entities.DraftTestReport {
	var rep entities.DraftTestReport
	if len(rawYAML) > entities.MaxDraftYAMLBytes {
		rep.Errors = append(rep.Errors, "template draft exceeds 2 KB limit")
		return rep
	}
	var doc draftYAMLDoc
	if err := yaml.Unmarshal([]byte(rawYAML), &doc); err != nil {
		rep.Errors = append(rep.Errors, fmt.Sprintf("invalid yaml: %v", err))
		return rep
	}
	if strings.TrimSpace(doc.ID) == "" {
		rep.Errors = append(rep.Errors, "id is required")
	}
	if strings.TrimSpace(doc.BankID) == "" {
		rep.Errors = append(rep.Errors, "bank_id is required")
	}
	if strings.TrimSpace(doc.Pattern) == "" {
		rep.Errors = append(rep.Errors, "pattern is required")
	} else if err := LintPattern(doc.Pattern); err != nil {
		rep.Errors = append(rep.Errors, fmt.Sprintf("pattern: %v", err))
	}
	if len(v.AllowedTaxonomy) > 0 && strings.TrimSpace(doc.CategoryID) != "" {
		if _, ok := v.AllowedTaxonomy[doc.CategoryID]; !ok {
			rep.Errors = append(rep.Errors, fmt.Sprintf("unknown taxonomy category_id %q", doc.CategoryID))
		}
	}

	if len(rep.Errors) == 0 && len(doc.Fixtures) > 0 {
		re, err := regexp.Compile(doc.Pattern)
		if err != nil {
			rep.Errors = append(rep.Errors, fmt.Sprintf("compile pattern: %v", err))
		} else {
			for i, fx := range doc.Fixtures {
				wantMatch := true
				if fx.Matched != nil {
					wantMatch = *fx.Matched
				}
				gotMatch := re.MatchString(fx.Input)
				if gotMatch == wantMatch {
					rep.FixturesPassed++
				} else {
					rep.FixturesFailed++
					fid := fx.ID
					if fid == "" {
						fid = fmt.Sprintf("fixture-%d", i+1)
					}
					rep.FailedFixtureIDs = append(rep.FailedFixtureIDs, fid)
				}
			}
			if rep.FixturesFailed > 0 {
				rep.Errors = append(rep.Errors, fmt.Sprintf("%d fixture(s) failed", rep.FixturesFailed))
			}
		}
	}

	rep.Valid = len(rep.Errors) == 0
	return rep
}
