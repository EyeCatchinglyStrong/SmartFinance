package sync

import (
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"time"
)

const MaxClockSkew = 5 * time.Minute

var (
	ErrInvalidTable  = errors.New("invalid_table")
	ErrInvalidFields = errors.New("invalid_fields")
	ErrClockSkew     = errors.New("clock_skew")
	ErrInvalidAmount = errors.New("invalid_minor_units")
)

var tableAllowlists = map[string]map[string]struct{}{
	"accounts": setOf(
		"kind", "bank_id", "initial_balance_minor", "reported_balance_minor",
		"reported_at", "is_primary", "archived_at", "color_token",
		"alias", "bin6", "last4",
	),
	"transactions": setOf(
		"account_id", "occurred_at", "amount_minor", "currency", "direction",
		"type", "category_id", "user_category_id", "class_level", "status",
		"source", "transfer_group_id",
		"merchant_name", "merchant_key", "note", "reference_code",
	),
	"transaction_splits": setOf(
		"transaction_id", "category_id", "user_category_id", "amount_minor",
		"is_business", "note",
	),
	"user_categories": setOf(
		"parent_category_id", "icon", "color_token", "name",
	),
	"rules": setOf(
		"category_id", "user_category_id", "match_kind", "priority", "pattern",
	),
	"budgets": setOf(
		"category_id", "user_category_id", "limit_amount_minor", "currency",
		"effective_from_ym", "removed_from_ym",
	),
}

func setOf(keys ...string) map[string]struct{} {
	m := make(map[string]struct{}, len(keys))
	for _, k := range keys {
		m[k] = struct{}{}
	}
	return m
}

// ValidatePayloadFields verifies table is one of the 6 sync tables and every field in payload
// is in that table's explicit allowlist (rejects raw_sms or any unknown field with ErrInvalidFields).
func ValidatePayloadFields(table string, payload map[string]any) error {
	allowed, ok := tableAllowlists[table]
	if !ok {
		return fmt.Errorf("%w: %s", ErrInvalidTable, table)
	}
	for k := range payload {
		if _, ok := allowed[k]; !ok {
			return fmt.Errorf("%w: field %q not allowed on table %s", ErrInvalidFields, k, table)
		}
	}
	return nil
}

// ValidateClockSkew rejects client updated_at timestamps more than 5 minutes in the future.
func ValidateClockSkew(now, updatedAt time.Time) error {
	if updatedAt.UTC().After(now.UTC().Add(MaxClockSkew)) {
		return fmt.Errorf("%w: updated_at exceeds server time by > %s", ErrClockSkew, MaxClockSkew)
	}
	return nil
}

// ParseMinorUnits strictly parses an integer Rial minor-unit value without accepting floats (INV-7).
func ParseMinorUnits(v any) (int64, error) {
	switch n := v.(type) {
	case int64:
		return n, nil
	case int:
		return int64(n), nil
	case json.Number:
		i, err := n.Int64()
		if err != nil {
			return 0, fmt.Errorf("%w: %v", ErrInvalidAmount, err)
		}
		return i, nil
	case float64:
		if math.IsNaN(n) || math.IsInf(n, 0) || math.Trunc(n) != n {
			return 0, fmt.Errorf("%w: non-integer amount %v", ErrInvalidAmount, n)
		}
		return int64(n), nil
	default:
		return 0, fmt.Errorf("%w: unsupported type %T", ErrInvalidAmount, v)
	}
}
