package scrub_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/scrub"
)

type vectorFile struct {
	Cases []vectorCase `json:"cases"`
}

type vectorCase struct {
	ID       string `json:"id"`
	Category string `json:"category"`
	Input    string `json:"input"`
	Options  struct {
		Counterparty *string  `json:"counterparty"`
		NameMarkers  []string `json:"name_markers"`
	} `json:"options"`
	Expected string `json:"expected"`
}

func loadVectors(t *testing.T) []vectorCase {
	t.Helper()
	raw, err := os.ReadFile(filepath.Join("..", "..", "..", "..", "..", "testdata", "scrubber-vectors.json"))
	if err != nil {
		t.Fatalf("read scrubber-vectors.json: %v", err)
	}
	var vf vectorFile
	if err := json.Unmarshal(raw, &vf); err != nil {
		t.Fatalf("unmarshal scrubber-vectors.json: %v", err)
	}
	if len(vf.Cases) < 40 {
		t.Fatalf("expected >= 40 vectors, got %d", len(vf.Cases))
	}
	return vf.Cases
}

func TestScrubber_SharedVectors(t *testing.T) {
	for _, tc := range loadVectors(t) {
		t.Run(tc.ID, func(t *testing.T) {
			s := scrub.New(tc.Options.NameMarkers...)
			counterparty := ""
			if tc.Options.Counterparty != nil {
				counterparty = *tc.Options.Counterparty
			}
			if got := s.Scrub(tc.Input, counterparty); got != tc.Expected {
				t.Errorf("Scrub(%q)\n got  %q\n want %q", tc.Input, got, tc.Expected)
			}
		})
	}
}

func TestScrubber_NoSensitiveValueSurvives(t *testing.T) {
	leak := regexp.MustCompile(`IR[0-9]{24}|(?:^|[^0-9])09[0-9]{9}(?:$|[^0-9])`)
	s := scrub.New("به نام", "از طرف", "انتقال به")
	for _, tc := range loadVectors(t) {
		if tc.Category == "kept" {
			continue
		}
		if out := s.Scrub(tc.Input, ""); leak.MatchString(out) {
			t.Errorf("%s: sensitive value survived: %q", tc.ID, out)
		}
	}
}

func TestScrubber_Idempotent(t *testing.T) {
	for _, tc := range loadVectors(t) {
		s := scrub.New(tc.Options.NameMarkers...)
		once := s.Scrub(tc.Input, "")
		if twice := s.Scrub(once, ""); twice != once {
			t.Errorf("%s: not idempotent: %q then %q", tc.ID, once, twice)
		}
	}
}

func TestScrubber_BlankMarkersIgnored(t *testing.T) {
	s := scrub.New("", "   ")
	in := "به نام علی رضایی"
	if got := s.Scrub(in, ""); got != in {
		t.Errorf("got %q, want unchanged", got)
	}
}

func TestScrubber_MarkerInsideWordIsNotAMarker(t *testing.T) {
	s := scrub.New("به نام")
	in := "ابه نام علی"
	if got := s.Scrub(in, ""); strings.Contains(got, scrub.Mask) {
		t.Errorf("marker inside a word must not trigger: %q", got)
	}
}

func TestNormalizeDigits(t *testing.T) {
	if got := scrub.NormalizeDigits("۰۱۲۳۴۵۶۷۸۹ ٠١٢٣٤٥٦٧٨٩ 5"); got != "0123456789 0123456789 5" {
		t.Errorf("got %q", got)
	}
}
