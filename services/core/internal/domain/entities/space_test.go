package entities

import (
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestSpaceValidate(t *testing.T) {
	valid := &Space{
		ID:         uuidv7.New(),
		NameEnc:    []byte("enc-name"),
		DEKWrapped: []byte("wrapped"),
		KEKID:      "kek-v1",
		Currency:   "IRR",
	}
	if err := valid.Validate(); err != nil {
		t.Fatalf("expected valid space, got %v", err)
	}

	cases := []struct {
		name   string
		mutate func(*Space)
	}{
		{"non-IRR currency", func(s *Space) { s.Currency = "USD" }},
		{"empty name_enc", func(s *Space) { s.NameEnc = nil }},
		{"empty dek_wrapped", func(s *Space) { s.DEKWrapped = nil }},
		{"empty kek_id", func(s *Space) { s.KEKID = "" }},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			cp := *valid
			tc.mutate(&cp)
			if err := cp.Validate(); err == nil {
				t.Fatalf("expected error for %s, got nil", tc.name)
			}
		})
	}
}

func TestSpaceCanAddMember(t *testing.T) {
	if err := CanAddSpaceMember(19); err != nil {
		t.Fatalf("expected 19 active members to allow adding 20th, got %v", err)
	}
	if err := CanAddSpaceMember(MaxSpaceMembers); err == nil {
		t.Fatal("expected error when space already has 20 active members")
	}
}

func TestSpaceMemberValidate(t *testing.T) {
	uid := uuidv7.New()
	validUser := &SpaceMember{
		ID:      uuidv7.New(),
		SpaceID: uuidv7.New(),
		UserID:  &uid,
		Role:    SpaceRoleOwner,
		Kind:    SpaceMemberKindUser,
	}
	if err := validUser.Validate(); err != nil {
		t.Fatalf("expected valid user member, got %v", err)
	}

	validPlaceholder := &SpaceMember{
		ID:      uuidv7.New(),
		SpaceID: uuidv7.New(),
		Role:    SpaceRoleMember,
		Kind:    SpaceMemberKindPlaceholder,
	}
	if err := validPlaceholder.Validate(); err != nil {
		t.Fatalf("expected valid placeholder member, got %v", err)
	}

	invalid := []struct {
		name string
		m    SpaceMember
	}{
		{"bad role", SpaceMember{Role: "admin", Kind: SpaceMemberKindPlaceholder}},
		{"bad kind", SpaceMember{Role: SpaceRoleMember, Kind: "bot"}},
		{"user kind without user_id", SpaceMember{Role: SpaceRoleMember, Kind: SpaceMemberKindUser}},
		{"placeholder kind with user_id", SpaceMember{Role: SpaceRoleMember, Kind: SpaceMemberKindPlaceholder, UserID: &uid}},
	}
	for _, tc := range invalid {
		t.Run(tc.name, func(t *testing.T) {
			if err := tc.m.Validate(); err == nil {
				t.Fatalf("expected error for %s", tc.name)
			}
		})
	}
}

func TestSpaceExpenseValidate(t *testing.T) {
	m1 := uuidv7.New()
	m2 := uuidv7.New()
	valid := &SpaceExpense{
		ID:                uuidv7.New(),
		SpaceID:           uuidv7.New(),
		PaidByMemberID:    m1,
		CreatedByMemberID: m1,
		TotalAmountMinor:  1000,
		Currency:          "IRR",
		DescriptionEnc:    []byte("dinner"),
		SplitType:         SplitTypeEqual,
		OccurredAt:        time.Now(),
		Shares: []Share{
			{MemberID: m1, AmountMinor: 500},
			{MemberID: m2, AmountMinor: 500},
		},
	}
	if err := valid.Validate(); err != nil {
		t.Fatalf("expected valid expense, got %v", err)
	}

	cases := []struct {
		name   string
		mutate func(*SpaceExpense)
	}{
		{"non-IRR currency", func(e *SpaceExpense) { e.Currency = "EUR" }},
		{"zero total", func(e *SpaceExpense) { e.TotalAmountMinor = 0 }},
		{"negative total", func(e *SpaceExpense) { e.TotalAmountMinor = -10 }},
		{"bad split type", func(e *SpaceExpense) { e.SplitType = "weighted" }},
		{"empty shares", func(e *SpaceExpense) { e.Shares = nil }},
		{"negative share", func(e *SpaceExpense) {
			e.Shares = []Share{{MemberID: m1, AmountMinor: -1}, {MemberID: m2, AmountMinor: 1001}}
		}},
		{"shares sum mismatch", func(e *SpaceExpense) {
			e.Shares = []Share{{MemberID: m1, AmountMinor: 500}, {MemberID: m2, AmountMinor: 499}}
		}},
		{"duplicate member share", func(e *SpaceExpense) {
			e.Shares = []Share{{MemberID: m1, AmountMinor: 500}, {MemberID: m1, AmountMinor: 500}}
		}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			cp := *valid
			cp.Shares = append([]Share(nil), valid.Shares...)
			tc.mutate(&cp)
			if err := cp.Validate(); err == nil {
				t.Fatalf("expected error for %s, got nil", tc.name)
			}
		})
	}
}

func TestSettlementValidate(t *testing.T) {
	m1 := uuidv7.New()
	m2 := uuidv7.New()
	valid := &Settlement{
		ID:                uuidv7.New(),
		SpaceID:           uuidv7.New(),
		FromMemberID:      m1,
		ToMemberID:        m2,
		AmountMinor:       500000,
		Currency:          "IRR",
		Status:            SettlementStatusPending,
		CreatedByMemberID: m1,
	}
	if err := valid.Validate(); err != nil {
		t.Fatalf("expected valid settlement, got %v", err)
	}

	cases := []struct {
		name   string
		mutate func(*Settlement)
	}{
		{"non-IRR currency", func(s *Settlement) { s.Currency = "USDT" }},
		{"zero amount", func(s *Settlement) { s.AmountMinor = 0 }},
		{"same member", func(s *Settlement) { s.ToMemberID = m1 }},
		{"bad status", func(s *Settlement) { s.Status = "settled" }},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			cp := *valid
			tc.mutate(&cp)
			if err := cp.Validate(); err == nil {
				t.Fatalf("expected error for %s, got nil", tc.name)
			}
		})
	}
}
