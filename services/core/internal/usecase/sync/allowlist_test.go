package sync

import (
	"encoding/json"
	"errors"
	"testing"
	"time"
)

func TestValidatePayloadFields(t *testing.T) {
	validCases := map[string]map[string]any{
		"accounts":           {"kind": "bank", "initial_balance_minor": int64(1000), "alias": "ملّت"},
		"transactions":       {"account_id": "a1", "amount_minor": int64(5000), "merchant_name": "اسنپ"},
		"transaction_splits": {"transaction_id": "t1", "amount_minor": int64(2500), "note": "نصف"},
		"user_categories":    {"parent_category_id": "food", "name": "کافه"},
		"rules":              {"category_id": "food", "match_kind": "contains", "pattern": "اسنپ"},
		"budgets":            {"category_id": "food", "limit_amount_minor": int64(100000), "effective_from_ym": 140508},
	}
	for tbl, payload := range validCases {
		if err := ValidatePayloadFields(tbl, payload); err != nil {
			t.Fatalf("expected valid payload for %s, got %v", tbl, err)
		}
		bad := map[string]any{"raw_sms": "never allowed"}
		for k, v := range payload {
			bad[k] = v
		}
		if err := ValidatePayloadFields(tbl, bad); !errors.Is(err, ErrInvalidFields) {
			t.Fatalf("expected ErrInvalidFields for %s with raw_sms, got %v", tbl, err)
		}
	}

	if err := ValidatePayloadFields("unknown_table", map[string]any{}); !errors.Is(err, ErrInvalidTable) {
		t.Fatalf("expected ErrInvalidTable, got %v", err)
	}
}

func TestValidateClockSkew(t *testing.T) {
	now := time.Date(2026, 11, 21, 12, 0, 0, 0, time.UTC)
	if err := ValidateClockSkew(now, now.Add(4*time.Minute)); err != nil {
		t.Fatalf("4m skew should be allowed, got %v", err)
	}
	if err := ValidateClockSkew(now, now.Add(6*time.Minute)); !errors.Is(err, ErrClockSkew) {
		t.Fatalf("6m skew should fail with ErrClockSkew, got %v", err)
	}
}

func TestParseMinorUnits(t *testing.T) {
	if got, err := ParseMinorUnits(json.Number("428500000")); err != nil || got != 428500000 {
		t.Fatalf("expected 428500000, got %d err=%v", got, err)
	}
	if _, err := ParseMinorUnits(json.Number("12.34")); !errors.Is(err, ErrInvalidAmount) {
		t.Fatalf("expected ErrInvalidAmount for decimal json.Number, got %v", err)
	}
	if _, err := ParseMinorUnits(12.5); !errors.Is(err, ErrInvalidAmount) {
		t.Fatalf("expected ErrInvalidAmount for float, got %v", err)
	}
}
