package spaces

import (
	"context"
	"fmt"
	"sort"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// ExpenseShareInput specifies one participant's split input.
type ExpenseShareInput struct {
	MemberID    uuidv7.UUID
	AmountMinor int64 // used for exact
	PercentBP   *int  // used for percent (basis points, sum == 10000)
}

// AddExpenseInput is the input to Service.AddExpense.
type AddExpenseInput struct {
	SpaceID          uuidv7.UUID
	ActorMemberID    uuidv7.UUID
	ActorUserID      uuidv7.UUID
	PaidByMemberID   uuidv7.UUID
	TotalAmountMinor int64
	Description      string
	SplitType        entities.SplitType
	OccurredAt       time.Time
	Participants     []ExpenseShareInput
}

// AddExpense computes shares (equal/exact/percent) using money.Allocate, encrypts the description,
// and writes the expense + shares atomically inside a UnitOfWork transaction.
func (s *Service) AddExpense(ctx context.Context, in AddExpenseInput) (*entities.SpaceExpense, error) {
	if in.TotalAmountMinor <= 0 {
		return nil, fmt.Errorf("%w: total_amount_minor must be positive", ErrValidation)
	}
	if strings.TrimSpace(in.Description) == "" {
		return nil, fmt.Errorf("%w: description is required", ErrValidation)
	}
	if len(in.Participants) == 0 {
		return nil, fmt.Errorf("%w: at least one participant is required", ErrValidation)
	}

	// Sort participants deterministically by MemberID for remainder allocation (013 R1).
	parts := append([]ExpenseShareInput(nil), in.Participants...)
	sort.Slice(parts, func(i, j int) bool {
		return parts[i].MemberID.String() < parts[j].MemberID.String()
	})

	shares := make([]entities.Share, len(parts))
	switch in.SplitType {
	case entities.SplitTypeEqual:
		weights := make([]int64, len(parts))
		for i := range weights {
			weights[i] = 1
		}
		alloc, err := money.Allocate(money.FromRials(in.TotalAmountMinor), weights)
		if err != nil {
			return nil, fmt.Errorf("%w: %v", ErrValidation, err)
		}
		for i, p := range parts {
			shares[i] = entities.Share{MemberID: p.MemberID, AmountMinor: alloc[i].Amount()}
		}
	case entities.SplitTypePercent:
		weights := make([]int64, len(parts))
		var bpSum int
		for i, p := range parts {
			if p.PercentBP == nil || *p.PercentBP < 0 {
				return nil, fmt.Errorf("%w: percent_bp must be non-negative", ErrValidation)
			}
			weights[i] = int64(*p.PercentBP)
			bpSum += *p.PercentBP
		}
		if bpSum != 10000 {
			return nil, fmt.Errorf("%w: percent_bp sum must equal 10000", ErrValidation)
		}
		alloc, err := money.Allocate(money.FromRials(in.TotalAmountMinor), weights)
		if err != nil {
			return nil, fmt.Errorf("%w: %v", ErrValidation, err)
		}
		for i, p := range parts {
			bp := *p.PercentBP
			shares[i] = entities.Share{MemberID: p.MemberID, AmountMinor: alloc[i].Amount(), PercentBP: &bp}
		}
	case entities.SplitTypeExact:
		var sum int64
		for i, p := range parts {
			if p.AmountMinor < 0 {
				return nil, fmt.Errorf("%w: exact share amount must be non-negative", ErrValidation)
			}
			sum += p.AmountMinor
			shares[i] = entities.Share{MemberID: p.MemberID, AmountMinor: p.AmountMinor}
		}
		if sum != in.TotalAmountMinor {
			return nil, fmt.Errorf("%w: exact shares sum (%d) != total (%d)", ErrValidation, sum, in.TotalAmountMinor)
		}
	default:
		return nil, fmt.Errorf("%w: unknown split_type %q", ErrValidation, in.SplitType)
	}

	var created *entities.SpaceExpense
	run := func(repoFn func() error) error {
		return repoFn()
	}
	if s.uow != nil {
		run = func(repoFn func() error) error {
			return s.uow.WithTransaction(func(_ ports.RepositoryFactory) error {
				return repoFn()
			})
		}
	}

	err := run(func() error {
		sp, err := s.repo.GetSpaceByID(ctx, in.SpaceID)
		if err != nil {
			return err
		}
		payer, err := s.repo.GetMemberByID(ctx, in.SpaceID, in.PaidByMemberID)
		if err != nil || payer.LeftAt != nil {
			return fmt.Errorf("%w: paid_by_member_id must be an active space member", ErrValidation)
		}
		for _, sh := range shares {
			m, err := s.repo.GetMemberByID(ctx, in.SpaceID, sh.MemberID)
			if err != nil || m.LeftAt != nil {
				return fmt.Errorf("%w: share member %s must be an active space member", ErrValidation, sh.MemberID)
			}
		}

		expID := uuidv7.New()
		dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID)
		if err != nil {
			return err
		}
		descEnc, err := s.keyring.EncryptField(dek, []byte(strings.TrimSpace(in.Description)), sp.ID.String(), "space_expenses", "description_enc", expID.String())
		if err != nil {
			return err
		}
		occ := in.OccurredAt
		if occ.IsZero() {
			occ = time.Now().UTC()
		}
		exp := &entities.SpaceExpense{
			ID:                expID,
			SpaceID:           in.SpaceID,
			PaidByMemberID:    in.PaidByMemberID,
			CreatedByMemberID: in.ActorMemberID,
			TotalAmountMinor:  in.TotalAmountMinor,
			Currency:          entities.SpaceCurrencyIRR,
			DescriptionEnc:    descEnc,
			SplitType:         in.SplitType,
			OccurredAt:        occ,
			Shares:            shares,
		}
		if err := s.repo.CreateExpense(ctx, exp); err != nil {
			return err
		}
		created = exp
		return nil
	})
	if err != nil {
		return nil, err
	}
	s.recordAudit(ctx, in.ActorUserID, "space.expense_created", created.ID)
	return created, nil
}

// DeleteExpense soft-deletes an expense.
func (s *Service) DeleteExpense(ctx context.Context, actorUserID, spaceID, expenseID uuidv7.UUID) error {
	if err := s.repo.SoftDeleteExpense(ctx, spaceID, expenseID); err != nil {
		return err
	}
	s.recordAudit(ctx, actorUserID, "space.expense_deleted", expenseID)
	return nil
}
