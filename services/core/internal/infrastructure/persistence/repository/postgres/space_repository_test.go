package postgres

import (
	"context"
	"crypto/rand"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestSpaceRepository_Integration(t *testing.T) {
	db := getTestDB(t)
	ctx := context.Background()

	userRepo := NewUserRepository(db)
	spaceRepo := NewSpaceRepository(db)

	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)
	ownerUser := &entities.User{
		PhoneHMAC:  hmac,
		Role:       enums.UserRoleUser,
		DEKWrapped: []byte("dek"),
		KEKID:      "kek-1",
	}
	if err := userRepo.Create(ctx, ownerUser); err != nil {
		t.Fatalf("create user: %v", err)
	}
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, ownerUser.ID.ToGoogleUUID()).Error
	})

	inviteHMAC := make([]byte, 32)
	_, _ = rand.Read(inviteHMAC)
	space := &entities.Space{
		NameEnc:        []byte("enc-trip"),
		DEKWrapped:     []byte("space-dek"),
		KEKID:          "kek-1",
		InviteCodeHMAC: inviteHMAC,
		Currency:       entities.SpaceCurrencyIRR,
		CreatedBy:      &ownerUser.ID,
	}
	ownerMember := &entities.SpaceMember{
		UserID:      &ownerUser.ID,
		NicknameEnc: []byte("ali-enc"),
		Role:        entities.SpaceRoleOwner,
		Kind:        entities.SpaceMemberKindUser,
	}
	if err := spaceRepo.CreateSpace(ctx, space, ownerMember); err != nil {
		t.Fatalf("CreateSpace: %v", err)
	}
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.spaces WHERE id = ?`, space.ID.ToGoogleUUID()).Error
	})

	placeholder := &entities.SpaceMember{
		SpaceID:     space.ID,
		NicknameEnc: []byte("sara-enc"),
		Role:        entities.SpaceRoleMember,
		Kind:        entities.SpaceMemberKindPlaceholder,
	}
	if err := spaceRepo.AddMember(ctx, placeholder); err != nil {
		t.Fatalf("AddMember: %v", err)
	}

	exp := &entities.SpaceExpense{
		SpaceID:           space.ID,
		PaidByMemberID:    ownerMember.ID,
		CreatedByMemberID: ownerMember.ID,
		TotalAmountMinor:  100000,
		Currency:          entities.SpaceCurrencyIRR,
		DescriptionEnc:    []byte("dinner-enc"),
		SplitType:         entities.SplitTypeEqual,
		OccurredAt:        time.Now(),
		Shares: []entities.Share{
			{MemberID: ownerMember.ID, AmountMinor: 50000},
			{MemberID: placeholder.ID, AmountMinor: 50000},
		},
	}
	if err := spaceRepo.CreateExpense(ctx, exp); err != nil {
		t.Fatalf("CreateExpense: %v", err)
	}

	balances, err := spaceRepo.ComputeMemberBalances(ctx, space.ID)
	if err != nil {
		t.Fatalf("ComputeMemberBalances: %v", err)
	}
	if balances[ownerMember.ID] != 50000 || balances[placeholder.ID] != -50000 {
		t.Fatalf("unexpected balances: %+v", balances)
	}

	st := &entities.Settlement{
		SpaceID:           space.ID,
		FromMemberID:      placeholder.ID,
		ToMemberID:        ownerMember.ID,
		AmountMinor:       50000,
		Currency:          entities.SpaceCurrencyIRR,
		CreatedByMemberID: ownerMember.ID,
	}
	if err := spaceRepo.CreateSettlement(ctx, st); err != nil {
		t.Fatalf("CreateSettlement: %v", err)
	}
	if _, err := spaceRepo.ConfirmSettlement(ctx, space.ID, st.ID, time.Now()); err != nil {
		t.Fatalf("ConfirmSettlement: %v", err)
	}

	balancesAfter, err := spaceRepo.ComputeMemberBalances(ctx, space.ID)
	if err != nil {
		t.Fatalf("ComputeMemberBalances after settlement: %v", err)
	}
	if balancesAfter[ownerMember.ID] != 0 || balancesAfter[placeholder.ID] != 0 {
		t.Fatalf("expected zeroed balances after settlement, got %+v", balancesAfter)
	}

	// Verify ListSpacesForUser
	spaces, err := spaceRepo.ListSpacesForUser(ctx, ownerUser.ID)
	if err != nil || len(spaces) == 0 {
		t.Fatalf("ListSpacesForUser: err=%v len=%d", err, len(spaces))
	}

	// Verify nonexistent returns ErrNotFound
	if _, err := spaceRepo.GetSpaceByID(ctx, uuidv7.New()); err == nil {
		t.Fatal("expected ErrNotFound for unknown space")
	}
}
