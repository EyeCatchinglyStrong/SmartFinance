package money_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strconv"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

type formatVector struct {
	Rials          string `json:"rials"`
	TomanDisplayFa string `json:"toman_display_fa"`
	RialDisplayFa  string `json:"rial_display_fa"`
}

func findVectorsFile(t *testing.T) string {
	t.Helper()
	// Check candidates: relative to package, relative to module root, or git root
	candidates := []string{
		"../../../../testdata/money-format-vectors.json",
		"../../testdata/money-format-vectors.json",
		"testdata/money-format-vectors.json",
	}

	for _, rel := range candidates {
		abs, err := filepath.Abs(rel)
		if err == nil {
			if _, err := os.Stat(abs); err == nil {
				return abs
			}
		}
	}

	// Search upwards for testdata/money-format-vectors.json
	dir, err := os.Getwd()
	if err == nil {
		for i := 0; i < 6; i++ {
			candidate := filepath.Join(dir, "testdata", "money-format-vectors.json")
			if _, err := os.Stat(candidate); err == nil {
				return candidate
			}
			parent := filepath.Dir(dir)
			if parent == dir {
				break
			}
			dir = parent
		}
	}

	t.Fatalf("could not find testdata/money-format-vectors.json")
	return ""
}

func TestMoneyFormatVectors(t *testing.T) {
	path := findVectorsFile(t)
	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("failed to read vectors file at %s: %v", path, err)
	}

	var vectors []formatVector
	if err := json.Unmarshal(data, &vectors); err != nil {
		t.Fatalf("failed to unmarshal format vectors: %v", err)
	}

	if len(vectors) < 20 {
		t.Fatalf("expected at least 20 vectors per spec, got %d", len(vectors))
	}

	for _, vec := range vectors {
		t.Run("rials="+vec.Rials, func(t *testing.T) {
			val, err := strconv.ParseInt(vec.Rials, 10, 64)
			if err != nil {
				t.Fatalf("invalid int64 rials %q: %v", vec.Rials, err)
			}

			m := money.FromRials(val)

			rialGot := m.FormatRialFa()
			if rialGot != vec.RialDisplayFa {
				t.Errorf("FormatRialFa() = %q, want %q for %d", rialGot, vec.RialDisplayFa, val)
			}

			tomanGot := m.FormatTomanFa()
			if tomanGot != vec.TomanDisplayFa {
				t.Errorf("FormatTomanFa() = %q, want %q for %d", tomanGot, vec.TomanDisplayFa, val)
			}

			// Also test standalone package helpers
			if hRial := money.FormatRialFa(val); hRial != vec.RialDisplayFa {
				t.Errorf("money.FormatRialFa(%d) = %q, want %q", val, hRial, vec.RialDisplayFa)
			}
			if hToman := money.FormatTomanFa(val); hToman != vec.TomanDisplayFa {
				t.Errorf("money.FormatTomanFa(%d) = %q, want %q", val, hToman, vec.TomanDisplayFa)
			}
		})
	}
}
