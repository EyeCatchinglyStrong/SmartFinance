package catalog

import (
	"encoding/json"
	"os"
	"testing"

	"gopkg.in/yaml.v3"
)

// TestProposalVectors runs templates as the AI service proposes them (018 T020) through
// everything that stands between an admin and a published bundle. The AI service keeps the
// file up to date and has no engine of its own.
func TestProposalVectors(t *testing.T) {
	raw, err := os.ReadFile("../../../../../testdata/template-proposal-vectors.json")
	if err != nil {
		t.Fatal(err)
	}
	var file struct {
		Vectors []struct {
			Name     string    `json:"name"`
			YAML     string    `json:"yaml"`
			Messages []Fixture `json:"messages"`
		} `json:"vectors"`
	}
	if err := json.Unmarshal(raw, &file); err != nil {
		t.Fatal(err)
	}
	if len(file.Vectors) == 0 {
		t.Fatal("no vectors")
	}

	for _, v := range file.Vectors {
		t.Run(v.Name, func(t *testing.T) {
			if report := NewDraftYAMLValidator(nil).ValidateDraftYAML(v.YAML); !report.Valid {
				t.Errorf("the draft is refused: %v", report.Errors)
			}

			var template map[string]any
			if err := yaml.Unmarshal([]byte(v.YAML), &template); err != nil {
				t.Fatal(err)
			}
			bundleJSON, err := json.Marshal(map[string]any{
				"bundle_version":   1,
				"taxonomy_version": 1,
				"banks": []any{map[string]any{
					"bank_id": "bank-mellat", "label_fa": "بانک نمونه",
					"senders": []string{"SAMPLE"}, "packages": []string{}, "bins": []string{},
				}},
				"templates": []any{template},
			})
			if err != nil {
				t.Fatal(err)
			}
			if err := validateSchema(repoSchema, bundleJSON); err != nil {
				t.Errorf("not in the bundle's schema: %v", err)
			}
			var bundle Bundle
			if err := json.Unmarshal(bundleJSON, &bundle); err != nil {
				t.Fatal(err)
			}
			if err := checkBundle(&bundle, &Taxonomy{Version: 1}); err != nil {
				t.Errorf("not publishable: %v", err)
			}

			bundle.Templates[0].Fixtures = append(bundle.Templates[0].Fixtures, v.Messages...)
			for _, err := range RunFixtures(&bundle) {
				t.Error(err)
			}
		})
	}
}
