package spaces

import (
	"bytes"
	"context"
	"crypto/rand"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type memSpaceRepo struct {
	spaces      map[uuidv7.UUID]*entities.Space
	members     map[uuidv7.UUID]*entities.SpaceMember
	expenses    map[uuidv7.UUID]*entities.SpaceExpense
	settlements map[uuidv7.UUID]*entities.Settlement
}

func newMemSpaceRepo() *memSpaceRepo {
	return &memSpaceRepo{
		spaces:      make(map[uuidv7.UUID]*entities.Space),
		members:     make(map[uuidv7.UUID]*entities.SpaceMember),
		expenses:    make(map[uuidv7.UUID]*entities.SpaceExpense),
		settlements: make(map[uuidv7.UUID]*entities.Settlement),
	}
}

func (r *memSpaceRepo) CreateSpace(_ context.Context, sp *entities.Space, owner *entities.SpaceMember) error {
	r.spaces[sp.ID] = sp
	if owner != nil {
		r.members[owner.ID] = owner
	}
	return nil
}

func (r *memSpaceRepo) GetSpaceByID(_ context.Context, id uuidv7.UUID) (*entities.Space, error) {
	sp, ok := r.spaces[id]
	if !ok || sp.DeletedAt != nil {
		return nil, postgres.ErrNotFound
	}
	return sp, nil
}

func (r *memSpaceRepo) GetSpaceByInviteCodeHMAC(_ context.Context, hmac []byte) (*entities.Space, error) {
	for _, sp := range r.spaces {
		if sp.DeletedAt == nil && bytes.Equal(sp.InviteCodeHMAC, hmac) {
			return sp, nil
		}
	}
	return nil, postgres.ErrNotFound
}

func (r *memSpaceRepo) ListSpacesForUser(_ context.Context, userID uuidv7.UUID) ([]*entities.Space, error) {
	var out []*entities.Space
	for _, m := range r.members {
		if m.LeftAt == nil && m.UserID != nil && *m.UserID == userID {
			if sp, ok := r.spaces[m.SpaceID]; ok && sp.DeletedAt == nil {
				out = append(out, sp)
			}
		}
	}
	return out, nil
}

func (r *memSpaceRepo) UpdateSpace(_ context.Context, sp *entities.Space) error {
	r.spaces[sp.ID] = sp
	return nil
}

func (r *memSpaceRepo) SoftDeleteSpace(_ context.Context, id uuidv7.UUID) error {
	sp, ok := r.spaces[id]
	if !ok || sp.DeletedAt != nil {
		return postgres.ErrNotFound
	}
	now := time.Now()
	sp.DeletedAt = &now
	return nil
}

func (r *memSpaceRepo) AddMember(_ context.Context, m *entities.SpaceMember) error {
	r.members[m.ID] = m
	return nil
}

func (r *memSpaceRepo) GetMemberByID(_ context.Context, spaceID, memberID uuidv7.UUID) (*entities.SpaceMember, error) {
	m, ok := r.members[memberID]
	if !ok || m.SpaceID != spaceID {
		return nil, postgres.ErrNotFound
	}
	return m, nil
}

func (r *memSpaceRepo) GetMemberByUserID(_ context.Context, spaceID, userID uuidv7.UUID) (*entities.SpaceMember, error) {
	for _, m := range r.members {
		if m.SpaceID == spaceID && m.LeftAt == nil && m.UserID != nil && *m.UserID == userID {
			return m, nil
		}
	}
	return nil, postgres.ErrNotFound
}

func (r *memSpaceRepo) ListActiveMembers(_ context.Context, spaceID uuidv7.UUID) ([]*entities.SpaceMember, error) {
	var out []*entities.SpaceMember
	for _, m := range r.members {
		if m.SpaceID == spaceID && m.LeftAt == nil {
			out = append(out, m)
		}
	}
	return out, nil
}

func (r *memSpaceRepo) CountActiveMembers(_ context.Context, spaceID uuidv7.UUID) (int, error) {
	c := 0
	for _, m := range r.members {
		if m.SpaceID == spaceID && m.LeftAt == nil {
			c++
		}
	}
	return c, nil
}

func (r *memSpaceRepo) UpdateMember(_ context.Context, m *entities.SpaceMember) error {
	r.members[m.ID] = m
	return nil
}

func (r *memSpaceRepo) CreateExpense(_ context.Context, e *entities.SpaceExpense) error {
	r.expenses[e.ID] = e
	return nil
}

func (r *memSpaceRepo) GetExpenseByID(_ context.Context, spaceID, expenseID uuidv7.UUID) (*entities.SpaceExpense, error) {
	e, ok := r.expenses[expenseID]
	if !ok || e.SpaceID != spaceID || e.DeletedAt != nil {
		return nil, postgres.ErrNotFound
	}
	return e, nil
}

func (r *memSpaceRepo) ListExpenses(_ context.Context, spaceID uuidv7.UUID, limit int, _ *time.Time, _ *uuidv7.UUID) ([]*entities.SpaceExpense, error) {
	var out []*entities.SpaceExpense
	for _, e := range r.expenses {
		if e.SpaceID == spaceID && e.DeletedAt == nil {
			out = append(out, e)
		}
	}
	if limit > 0 && len(out) > limit {
		out = out[:limit]
	}
	return out, nil
}

func (r *memSpaceRepo) SoftDeleteExpense(_ context.Context, spaceID, expenseID uuidv7.UUID) error {
	e, ok := r.expenses[expenseID]
	if !ok || e.SpaceID != spaceID || e.DeletedAt != nil {
		return postgres.ErrNotFound
	}
	now := time.Now()
	e.DeletedAt = &now
	return nil
}

func (r *memSpaceRepo) CreateSettlement(_ context.Context, st *entities.Settlement) error {
	r.settlements[st.ID] = st
	return nil
}

func (r *memSpaceRepo) GetSettlementByID(_ context.Context, spaceID, id uuidv7.UUID) (*entities.Settlement, error) {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != spaceID {
		return nil, postgres.ErrNotFound
	}
	return st, nil
}

func (r *memSpaceRepo) ListSettlements(_ context.Context, spaceID uuidv7.UUID) ([]*entities.Settlement, error) {
	var out []*entities.Settlement
	for _, st := range r.settlements {
		if st.SpaceID == spaceID {
			out = append(out, st)
		}
	}
	return out, nil
}

func (r *memSpaceRepo) ConfirmSettlement(_ context.Context, spaceID, id uuidv7.UUID, at time.Time) (*entities.Settlement, error) {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != spaceID || st.Status != entities.SettlementStatusPending {
		return nil, postgres.ErrNotFound
	}
	st.Status = entities.SettlementStatusConfirmed
	st.ConfirmedAt = &at
	return st, nil
}

func (r *memSpaceRepo) CancelSettlement(_ context.Context, spaceID, id uuidv7.UUID) error {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != spaceID || st.Status != entities.SettlementStatusPending {
		return postgres.ErrNotFound
	}
	st.Status = entities.SettlementStatusCancelled
	return nil
}

func (r *memSpaceRepo) ComputeMemberBalances(_ context.Context, spaceID uuidv7.UUID) (map[uuidv7.UUID]int64, error) {
	bal := make(map[uuidv7.UUID]int64)
	for _, m := range r.members {
		if m.SpaceID == spaceID && m.LeftAt == nil {
			bal[m.ID] = 0
		}
	}
	for _, e := range r.expenses {
		if e.SpaceID == spaceID && e.DeletedAt == nil {
			bal[e.PaidByMemberID] += e.TotalAmountMinor
			for _, sh := range e.Shares {
				bal[sh.MemberID] -= sh.AmountMinor
			}
		}
	}
	for _, st := range r.settlements {
		if st.SpaceID == spaceID && st.Status == entities.SettlementStatusConfirmed {
			bal[st.FromMemberID] += st.AmountMinor
			bal[st.ToMemberID] -= st.AmountMinor
		}
	}
	return bal, nil
}

type memJoinLimiter struct {
	failures map[uuidv7.UUID]int
}

func (l *memJoinLimiter) IsBlocked(_ context.Context, uid uuidv7.UUID) (bool, int, error) {
	if l.failures[uid] >= 10 {
		return true, 900, nil
	}
	return false, 0, nil
}

func (l *memJoinLimiter) RecordFailure(_ context.Context, uid uuidv7.UUID) (int, error) {
	l.failures[uid]++
	if l.failures[uid] >= 11 {
		return 900, nil
	}
	return 0, nil
}

type memAudit struct {
	actions []string
}

func (a *memAudit) Record(_ context.Context, _ uuidv7.UUID, action string, _ uuidv7.UUID) error {
	a.actions = append(a.actions, action)
	return nil
}

func newTestService(t *testing.T) (*Service, *memSpaceRepo, *memAudit) {
	t.Helper()
	kek := make([]byte, 32)
	_, _ = rand.Read(kek)
	provider, err := envelope.NewLocalKEKProvider("kek-test", kek)
	if err != nil {
		t.Fatal(err)
	}
	repo := newMemSpaceRepo()
	audit := &memAudit{}
	svc := NewService(repo, nil, envelope.NewSpaceKeyring(provider), []byte("invite-secret-32-bytes-long-key!"), &memJoinLimiter{failures: map[uuidv7.UUID]int{}}, audit)
	return svc, repo, audit
}

func TestSpacesEndToEndAndEncryptionLeakScan(t *testing.T) {
	ctx := context.Background()
	svc, repo, audit := newTestService(t)

	ownerUID := uuidv7.New()
	joinerUID := uuidv7.New()
	attackerUID := uuidv7.New()

	sum, err := svc.CreateSpace(ctx, ownerUID, "سفر شمال", "رضا تستی", 24*time.Hour)
	if err != nil {
		t.Fatalf("CreateSpace: %v", err)
	}
	if sum.InviteCode == "" {
		t.Fatal("expected invite code")
	}

	// Rate limit on 11th failed join
	for i := 0; i < 10; i++ {
		if _, _, err := svc.JoinSpace(ctx, attackerUID, "SF-BAD0-0000", "x", nil); !errors.Is(err, ErrInvalidInviteCode) {
			t.Fatalf("attempt %d: expected ErrInvalidInviteCode, got %v", i, err)
		}
	}
	if _, _, err := svc.JoinSpace(ctx, attackerUID, "SF-BAD0-0000", "x", nil); !errors.Is(err, ErrJoinRateLimited) {
		t.Fatalf("11th attempt: expected ErrJoinRateLimited, got %v", err)
	}

	// Rotate invalidates old code
	newCode, _, err := svc.RotateInviteCode(ctx, ownerUID, sum.Space.ID, 24*time.Hour)
	if err != nil {
		t.Fatalf("RotateInviteCode: %v", err)
	}
	if _, _, err := svc.JoinSpace(ctx, joinerUID, sum.InviteCode, "سارا تستی", nil); !errors.Is(err, ErrInvalidInviteCode) {
		t.Fatalf("expected old code rejected, got %v", err)
	}

	// Placeholder claim
	ph, err := svc.AddPlaceholderMember(ctx, ownerUID, sum.Space.ID, "مهمان تستی")
	if err != nil {
		t.Fatalf("AddPlaceholderMember: %v", err)
	}
	_, claimed, err := svc.JoinSpace(ctx, joinerUID, newCode, "سارا تستی", &ph.ID)
	if err != nil {
		t.Fatalf("JoinSpace claim placeholder: %v", err)
	}
	if claimed.Kind != entities.SpaceMemberKindUser || claimed.UserID == nil || *claimed.UserID != joinerUID {
		t.Fatalf("expected placeholder claimed by joiner, got %+v", claimed)
	}

	// Equal split expense
	exp, err := svc.AddExpense(ctx, AddExpenseInput{
		SpaceID:          sum.Space.ID,
		ActorMemberID:    sum.Owner.ID,
		ActorUserID:      ownerUID,
		PaidByMemberID:   sum.Owner.ID,
		TotalAmountMinor: 100000,
		Description:      "شام کباب",
		SplitType:        entities.SplitTypeEqual,
		Participants: []ExpenseShareInput{
			{MemberID: sum.Owner.ID},
			{MemberID: claimed.ID},
		},
	})
	if err != nil {
		t.Fatalf("AddExpense: %v", err)
	}

	// Exact mismatch -> ErrValidation
	if _, err := svc.AddExpense(ctx, AddExpenseInput{
		SpaceID:          sum.Space.ID,
		ActorMemberID:    sum.Owner.ID,
		ActorUserID:      ownerUID,
		PaidByMemberID:   sum.Owner.ID,
		TotalAmountMinor: 1000,
		Description:      "bad",
		SplitType:        entities.SplitTypeExact,
		Participants: []ExpenseShareInput{
			{MemberID: sum.Owner.ID, AmountMinor: 400},
			{MemberID: claimed.ID, AmountMinor: 400},
		},
	}); !errors.Is(err, ErrValidation) {
		t.Fatalf("expected ErrValidation on exact mismatch, got %v", err)
	}

	// DeleteSpace fails while balance != 0
	if err := svc.DeleteSpace(ctx, ownerUID, sum.Space.ID); !errors.Is(err, ErrNonZeroBalance) {
		t.Fatalf("expected ErrNonZeroBalance, got %v", err)
	}

	// Settlement: sender cannot confirm (ErrForbidden), receiver confirms (idempotent)
	st, err := svc.CreateSettlement(ctx, joinerUID, sum.Space.ID, claimed.ID, claimed.ID, sum.Owner.ID, 50000, nil)
	if err != nil {
		t.Fatalf("CreateSettlement: %v", err)
	}
	if _, err := svc.ConfirmSettlement(ctx, joinerUID, sum.Space.ID, claimed.ID, st.ID); !errors.Is(err, ErrForbidden) {
		t.Fatalf("expected ErrForbidden when sender confirms, got %v", err)
	}
	if _, err := svc.ConfirmSettlement(ctx, ownerUID, sum.Space.ID, sum.Owner.ID, st.ID); err != nil {
		t.Fatalf("ConfirmSettlement: %v", err)
	}
	if _, err := svc.ConfirmSettlement(ctx, ownerUID, sum.Space.ID, sum.Owner.ID, st.ID); err != nil {
		t.Fatalf("double ConfirmSettlement should be idempotent, got %v", err)
	}

	// Now balance == 0, RemoveMember succeeds
	if err := svc.RemoveMember(ctx, ownerUID, sum.Space.ID, claimed.ID); err != nil {
		t.Fatalf("RemoveMember: %v", err)
	}

	// OnUserDeleted tombstones owner membership without dropping balances
	if err := svc.OnUserDeleted(ctx, ownerUID); err != nil {
		t.Fatalf("OnUserDeleted: %v", err)
	}
	if repo.members[sum.Owner.ID].Kind != entities.SpaceMemberKindDeleted || repo.members[sum.Owner.ID].UserID != nil {
		t.Fatalf("expected tombstoned member, got %+v", repo.members[sum.Owner.ID])
	}

	// Encryption leak scan across stored ciphertexts and audit log actions
	for _, secret := range [][]byte{[]byte("سفر شمال"), []byte("شام کباب"), []byte("رضا تستی"), []byte("سارا تستی")} {
		if bytes.Contains(sum.Space.NameEnc, secret) || bytes.Contains(exp.DescriptionEnc, secret) || bytes.Contains(claimed.NicknameEnc, secret) {
			t.Fatalf("plaintext secret %q leaked into stored ciphertext", string(secret))
		}
	}
	if len(audit.actions) == 0 {
		t.Fatal("expected audit actions recorded")
	}
}
