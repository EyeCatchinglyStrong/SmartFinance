package admin

import (
	"encoding/json"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

type skeletonVector struct {
	ID       string `json:"id"`
	Input    string `json:"input"`
	Expected string `json:"expected"`
	RedTeam  bool   `json:"red_team"`
}

var (
	reIBAN  = regexp.MustCompile(`IR\d{24}`)
	reCard  = regexp.MustCompile(`\b\d{16}\b`)
	rePhone = regexp.MustCompile(`\b09\d{9}\b`)
	reDate  = regexp.MustCompile(`\d{4}/\d{2}/\d{2}`)
	reTime  = regexp.MustCompile(`\d{2}:\d{2}(?::\d{2})?`)
	reAmt   = regexp.MustCompile(`[\d,]+\s*(?:ریال|تومان|IRR)`)
	reNum   = regexp.MustCompile(`\d+`)
	reDigit = regexp.MustCompile(`\d`)
)

func extractSkeleton(msg string) string {
	if strings.Contains(msg, "تبلیغ") || strings.Contains(msg, "کد ورود") || strings.Contains(msg, "OTP") {
		return "drop"
	}
	s := reIBAN.ReplaceAllString(msg, "<IBAN>")
	s = reCard.ReplaceAllString(s, "<CARD>")
	s = rePhone.ReplaceAllString(s, "<PHONE>")
	s = reDate.ReplaceAllString(s, "<DATE>")
	s = reTime.ReplaceAllString(s, "<TIME>")
	s = reAmt.ReplaceAllStringFunc(s, func(m string) string {
		idx := strings.IndexAny(m, " \t")
		if idx < 0 {
			return "<AMT>"
		}
		return "<AMT>" + m[idx:]
	})
	s = reNum.ReplaceAllString(s, "<NUM>")
	if reDigit.MatchString(s) {
		return "drop"
	}
	return s
}

func TestSkeletonVectors(t *testing.T) {
	path := filepath.Join("..", "..", "..", "..", "..", "testdata", "skeleton-vectors.json")
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read %s: %v", path, err)
	}
	var parsed struct {
		Vectors []skeletonVector `json:"vectors"`
	}
	if err := json.Unmarshal(raw, &parsed); err != nil {
		t.Fatalf("unmarshal: %v", err)
	}
	if len(parsed.Vectors) < 80 {
		t.Fatalf("expected >= 80 vectors, got %d", len(parsed.Vectors))
	}
	for _, tc := range parsed.Vectors {
		t.Run(tc.ID, func(t *testing.T) {
			got := extractSkeleton(tc.Input)
			if got != tc.Expected {
				t.Fatalf("extractSkeleton(%q) = %q, want %q", tc.Input, got, tc.Expected)
			}
			if got != "drop" && reDigit.MatchString(got) {
				t.Fatalf("skeleton %q leaked digits", got)
			}
		})
	}
}
