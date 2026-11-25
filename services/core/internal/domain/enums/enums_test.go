package enums

import "testing"

func TestEnums_Values(t *testing.T) {
	if UserRoleUser != "user" || UserRoleAdmin != "admin" {
		t.Errorf("unexpected UserRole values")
	}
	if ActorTypeUser != "user" || ActorTypeSystem != "system" {
		t.Errorf("unexpected ActorType values")
	}
	if OutboxStatusPending != "pending" || OutboxStatusPublished != "published" || OutboxStatusFailed != "failed" {
		t.Errorf("unexpected OutboxStatus values")
	}
	if CategoryKindExpense != "expense" || CategoryKindAny != "any" {
		t.Errorf("unexpected CategoryKind values")
	}
	if TxnTypePurchase != "purchase" || TxnTypeRefund != "refund" {
		t.Errorf("unexpected TxnType values")
	}
	if ClassLevelUserRule != "user_rule" || ClassLevelLLM != "llm" {
		t.Errorf("unexpected ClassLevel values")
	}
}
