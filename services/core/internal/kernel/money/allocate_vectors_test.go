package money_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

type allocateVectorFile struct {
	Currency string           `json:"currency"`
	Vectors  []allocateVector `json:"vectors"`
}

type allocateVector struct {
	ID         string  `json:"id"`
	TotalMinor int64   `json:"total_minor"`
	Weights    []int64 `json:"weights"`
	Expected   []int64 `json:"expected"`
}

// TestAllocate_SharedMoneyAllocateVectors runs the vectors that the Dart allocator
// test also reads, so both languages agree on where remainder units go (008 T002).
func TestAllocate_SharedMoneyAllocateVectors(t *testing.T) {
	path := filepath.Join("..", "..", "..", "..", "..", "testdata", "money-allocate-vectors.json")
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read money-allocate-vectors.json: %v", err)
	}
	var vf allocateVectorFile
	if err := json.Unmarshal(raw, &vf); err != nil {
		t.Fatalf("unmarshal money-allocate-vectors.json: %v", err)
	}
	if len(vf.Vectors) < 20 {
		t.Fatalf("expected >= 20 vectors, got %d", len(vf.Vectors))
	}

	for _, tc := range vf.Vectors {
		t.Run(tc.ID, func(t *testing.T) {
			total, err := money.FromMinor(tc.TotalMinor, money.Currency(vf.Currency))
			if err != nil {
				t.Fatalf("FromMinor(%d): %v", tc.TotalMinor, err)
			}
			parts, err := money.Allocate(total, tc.Weights)
			if err != nil {
				t.Fatalf("Allocate(%d, %v): %v", tc.TotalMinor, tc.Weights, err)
			}
			if len(parts) != len(tc.Expected) {
				t.Fatalf("len(parts) = %d, want %d", len(parts), len(tc.Expected))
			}
			var sum int64
			for i, p := range parts {
				if p.Amount() != tc.Expected[i] {
					t.Errorf("part[%d] = %d, want %d", i, p.Amount(), tc.Expected[i])
				}
				sum += p.Amount()
			}
			if sum != tc.TotalMinor {
				t.Errorf("sum = %d, want %d", sum, tc.TotalMinor)
			}
		})
	}
}
