package money_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

type splitVectorFile struct {
	Version  string        `json:"version"`
	Currency string        `json:"currency"`
	Vectors  []splitVector `json:"vectors"`
}

type splitVector struct {
	ID         string  `json:"id"`
	Mode       string  `json:"mode"`
	TotalMinor int64   `json:"total_minor"`
	Weights    []int64 `json:"weights"`
	Expected   []int64 `json:"expected"`
}

func TestAllocate_SharedSplitVectors(t *testing.T) {
	path := filepath.Join("..", "..", "..", "..", "..", "testdata", "split-allocation-vectors.json")
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read split-allocation-vectors.json: %v", err)
	}
	var vf splitVectorFile
	if err := json.Unmarshal(raw, &vf); err != nil {
		t.Fatalf("unmarshal split-allocation-vectors.json: %v", err)
	}
	if len(vf.Vectors) < 60 {
		t.Fatalf("expected >= 60 vectors, got %d", len(vf.Vectors))
	}

	for _, tc := range vf.Vectors {
		t.Run(tc.ID, func(t *testing.T) {
			total, err := money.FromMinor(tc.TotalMinor, money.CurrencyIRR)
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
