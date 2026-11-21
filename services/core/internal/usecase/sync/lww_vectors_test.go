package sync

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
)

type lwwVector struct {
	Name     string     `json:"name"`
	Current  LWWVersion `json:"current"`
	Incoming LWWVersion `json:"incoming"`
	Expected LWWOutcome `json:"expected"`
}

type lwwVectorFile struct {
	Vectors []lwwVector `json:"vectors"`
}

func TestSyncLWWVectors(t *testing.T) {
	path := filepath.Join("..", "..", "..", "..", "..", "testdata", "sync-lww-vectors.json")
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read %s: %v", path, err)
	}
	var vf lwwVectorFile
	if err := json.Unmarshal(raw, &vf); err != nil {
		t.Fatalf("unmarshal vectors: %v", err)
	}
	if len(vf.Vectors) < 40 {
		t.Fatalf("expected >= 40 vectors, got %d", len(vf.Vectors))
	}
	for _, tc := range vf.Vectors {
		t.Run(tc.Name, func(t *testing.T) {
			got := CompareLWW(tc.Current, tc.Incoming)
			if got != tc.Expected {
				t.Fatalf("CompareLWW(%+v, %+v) = %s, want %s", tc.Current, tc.Incoming, got, tc.Expected)
			}
		})
	}
}
