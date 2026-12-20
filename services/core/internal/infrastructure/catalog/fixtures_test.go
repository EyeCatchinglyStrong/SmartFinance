package catalog

import (
	"encoding/json"
	"os"
	"path/filepath"
	"runtime"
	"testing"
	"time"
)

type normalizerVectors struct {
	JalaliDate []struct {
		Name      string `json:"name"`
		Input     string `json:"input"`
		Want      string `json:"want"`
		WantError bool   `json:"want_error"`
	} `json:"jalali_date"`
	TimeHM []struct {
		Name      string `json:"name"`
		Input     string `json:"input"`
		Want      string `json:"want"`
		WantError bool   `json:"want_error"`
	} `json:"time_hm"`
	MerchantClean []struct {
		Name  string `json:"name"`
		Input string `json:"input"`
		Want  string `json:"want"`
	} `json:"merchant_clean"`
	OccurredAt []struct {
		Name    string `json:"name"`
		Date    string `json:"date"`
		Time    string `json:"time"`
		WantUTC string `json:"want_utc"`
	} `json:"occurred_at"`
}

func loadNormalizerVectors(t *testing.T) normalizerVectors {
	t.Helper()
	_, thisFile, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("runtime.Caller failed")
	}
	path := filepath.Join(filepath.Dir(thisFile), "..", "..", "..", "..", "..", "testdata", "catalog-normalizer-vectors.json")
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("read %s: %v", path, err)
	}
	var v normalizerVectors
	if err := json.Unmarshal(raw, &v); err != nil {
		t.Fatalf("unmarshal vectors: %v", err)
	}
	return v
}

func TestNormalizerVectors_Parity(t *testing.T) {
	v := loadNormalizerVectors(t)

	for _, tc := range v.JalaliDate {
		t.Run("jalali_date/"+tc.Name, func(t *testing.T) {
			got, err := applyField(Field{Normalize: []string{"jalali_date"}}, tc.Input)
			if tc.WantError {
				if err == nil {
					t.Fatalf("jalali_date(%q) = %q, want error", tc.Input, got)
				}
				return
			}
			if err != nil {
				t.Fatalf("jalali_date(%q) unexpected error: %v", tc.Input, err)
			}
			if got != tc.Want {
				t.Fatalf("jalali_date(%q) = %q, want %q", tc.Input, got, tc.Want)
			}
		})
	}

	for _, tc := range v.TimeHM {
		t.Run("time_hm/"+tc.Name, func(t *testing.T) {
			got, err := applyField(Field{Normalize: []string{"time_hm"}}, tc.Input)
			if tc.WantError {
				if err == nil {
					t.Fatalf("time_hm(%q) = %q, want error", tc.Input, got)
				}
				return
			}
			if err != nil {
				t.Fatalf("time_hm(%q) unexpected error: %v", tc.Input, err)
			}
			if got != tc.Want {
				t.Fatalf("time_hm(%q) = %q, want %q", tc.Input, got, tc.Want)
			}
		})
	}

	for _, tc := range v.MerchantClean {
		t.Run("merchant_clean/"+tc.Name, func(t *testing.T) {
			got, err := applyField(Field{Normalize: []string{"merchant_clean"}}, tc.Input)
			if err != nil {
				t.Fatalf("merchant_clean(%q) unexpected error: %v", tc.Input, err)
			}
			if got != tc.Want {
				t.Fatalf("merchant_clean(%q) = %q, want %q", tc.Input, got, tc.Want)
			}
		})
	}

	for _, tc := range v.OccurredAt {
		t.Run("occurred_at/"+tc.Name, func(t *testing.T) {
			got, err := jalaliDateTimeToUTC(tc.Date, tc.Time)
			if err != nil {
				t.Fatalf("jalaliDateTimeToUTC(%q, %q) unexpected error: %v", tc.Date, tc.Time, err)
			}
			want, err := time.Parse(time.RFC3339, tc.WantUTC)
			if err != nil {
				t.Fatalf("parse want_utc %q: %v", tc.WantUTC, err)
			}
			if !got.Equal(want) {
				t.Fatalf("jalaliDateTimeToUTC(%q, %q) = %s, want %s", tc.Date, tc.Time, got.Format(time.RFC3339), want.Format(time.RFC3339))
			}
		})
	}
}

func TestRunFixtures_MerchantAndOccurredAt(t *testing.T) {
	b := &Bundle{
		Templates: []Template{
			{
				ID:      "test.full.v1",
				BankID:  "bank-test",
				Channel: "sms",
				Pattern: `(?P<dir>برداشت) (?P<amount>[0-9,]+) ریال (?P<merchant>[^|]+)\|(?P<date>[0-9/\-]+) (?P<time>[0-9:]+)`,
				Fields: map[string]Field{
					"direction": {Group: "dir", Map: map[string]string{"برداشت": "debit"}},
					"amount":    {Group: "amount", Normalize: []string{"persian_digits", "strip_separators"}},
					"merchant":  {Group: "merchant", Normalize: []string{"merchant_clean"}},
					"date":      {Group: "date", Normalize: []string{"jalali_date"}},
					"time":      {Group: "time", Normalize: []string{"time_hm"}},
				},
				Type: "purchase",
				Fixtures: []Fixture{
					{
						Input: "برداشت 250,000 ریال  :-- كافه\u00a0لميز * |1404/01/01 01:00:45",
						Expect: Expect{
							AmountMinor:  250000,
							Direction:    "debit",
							MerchantText: "کافه لمیز",
							OccurredAt:   "2025-03-20T21:30:00Z",
						},
					},
				},
			},
		},
	}

	if errs := RunFixtures(b); len(errs) != 0 {
		t.Fatalf("RunFixtures failed: %v", errs)
	}
}
