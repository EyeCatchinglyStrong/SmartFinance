package address_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
)

type Vector struct {
	ID            string            `json:"id"`
	Network       string            `json:"network"`
	Input         string            `json:"input"`
	Valid         bool              `json:"valid"`
	RefusedSecret bool              `json:"refused_secret"`
	Format        string            `json:"format"`
	Normalized    string            `json:"normalized"`
	Error         string            `json:"error"`
	URIParams     map[string]string `json:"uri_params"`
	Description   string            `json:"description"`
}

type VectorFile struct {
	Version     string   `json:"version"`
	Description string   `json:"description"`
	Vectors     []Vector `json:"vectors"`
}

func findVectorsFile(t *testing.T) string {
	dir, err := os.Getwd()
	if err != nil {
		t.Fatalf("failed to get wd: %v", err)
	}
	for {
		candidate := filepath.Join(dir, "testdata", "crypto-address-vectors.json")
		if _, err := os.Stat(candidate); err == nil {
			return candidate
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			break
		}
		dir = parent
	}
	t.Fatal("could not find testdata/crypto-address-vectors.json")
	return ""
}

func TestCryptoAddressVectors(t *testing.T) {
	path := findVectorsFile(t)
	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("failed to read vectors file: %v", err)
	}

	var vf VectorFile
	if err := json.Unmarshal(data, &vf); err != nil {
		t.Fatalf("failed to parse vectors JSON: %v", err)
	}

	if len(vf.Vectors) == 0 {
		t.Fatal("no test vectors found in crypto-address-vectors.json")
	}

	for _, v := range vf.Vectors {
		t.Run(v.ID, func(t *testing.T) {
			res, err := address.Validate(v.Network, v.Input)

			if v.RefusedSecret {
				if !res.RefusedSecret {
					t.Fatalf("expected secret refusal for vector %s, but got refused_secret=false", v.ID)
				}
				if res.Valid {
					t.Fatalf("refused secret vector %s must not be marked valid", v.ID)
				}
				if v.Error != "" && res.Error != v.Error {
					t.Errorf("error mismatch for %s: expected %s, got %s", v.ID, v.Error, res.Error)
				}
				return
			}

			if v.Valid {
				if err != nil {
					t.Fatalf("expected vector %s to be valid, got error: %v", v.ID, err)
				}
				if !res.Valid {
					t.Fatalf("expected vector %s to be valid, got valid=false", v.ID)
				}
				if v.Normalized != "" && res.Normalized != v.Normalized {
					t.Errorf("normalized mismatch for %s: expected %s, got %s", v.ID, v.Normalized, res.Normalized)
				}
				if len(v.URIParams) > 0 {
					for k, expectedVal := range v.URIParams {
						if actualVal, ok := res.URIParams[k]; !ok || actualVal != expectedVal {
							t.Errorf("URI param mismatch for %s[%s]: expected %s, got %s", v.ID, k, expectedVal, actualVal)
						}
					}
				}
			} else {
				if res.Valid {
					t.Fatalf("expected vector %s to be invalid, but got valid=true (normalized=%s)", v.ID, res.Normalized)
				}
				if v.Error != "" && res.Error != v.Error {
					t.Errorf("error mismatch for %s: expected %s, got %s", v.ID, v.Error, res.Error)
				}
			}
		})
	}
}
