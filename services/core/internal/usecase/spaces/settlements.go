package spaces

import (
	"context"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// CreateSettlement records a pending settlement from debtor to creditor.
func (s *Service) CreateSettlement(
	ctx context.Context,
	actorUserID, spaceID, actorMemberID, fromMemberID, toMemberID uuidv7.UUID,
	amountMinor int64,
	method *string,
) (*entities.Settlement, error) {
	if amountMinor <= 0 {
		return nil, fmt.Errorf("%w: amount_minor must be positive", ErrValidation)
	}
	if fromMemberID == toMemberID {
		return nil, fmt.Errorf("%w: from_member_id and to_member_id must differ", ErrValidation)
	}
	if _, err := s.repo.GetMemberByID(ctx, spaceID, fromMemberID); err != nil {
		return nil, fmt.Errorf("%w: invalid from_member_id", ErrValidation)
	}
	if _, err := s.repo.GetMemberByID(ctx, spaceID, toMemberID); err != nil {
		return nil, fmt.Errorf("%w: invalid to_member_id", ErrValidation)
	}

	st := &entities.Settlement{
		ID:                uuidv7.New(),
		SpaceID:           spaceID,
		FromMemberID:      fromMemberID,
		ToMemberID:        toMemberID,
		AmountMinor:       amountMinor,
		Currency:          entities.SpaceCurrencyIRR,
		Method:            method,
		Status:            entities.SettlementStatusPending,
		CreatedByMemberID: actorMemberID,
	}
	if err := s.repo.CreateSettlement(ctx, st); err != nil {
		return nil, err
	}
	s.recordAudit(ctx, actorUserID, "space.settlement_created", st.ID)
	return st, nil
}

// ConfirmSettlement confirms a pending settlement; only the receiver (ToMemberID) may confirm (013 FR-021).
// Double confirmation is idempotent; cancelled settlements cannot be confirmed (ErrConflict).
func (s *Service) ConfirmSettlement(ctx context.Context, actorUserID, spaceID, actorMemberID, settlementID uuidv7.UUID) (*entities.Settlement, error) {
	st, err := s.repo.GetSettlementByID(ctx, spaceID, settlementID)
	if err != nil {
		return nil, err
	}
	if st.ToMemberID != actorMemberID {
		return nil, fmt.Errorf("%w: only the settlement receiver can confirm", ErrForbidden)
	}
	if st.Status == entities.SettlementStatusConfirmed {
		return st, nil
	}
	if st.Status == entities.SettlementStatusCancelled {
		return nil, fmt.Errorf("%w: cancelled settlement cannot be confirmed", ErrConflict)
	}
	confirmed, err := s.repo.ConfirmSettlement(ctx, spaceID, settlementID, time.Now().UTC())
	if err != nil {
		return nil, err
	}
	s.recordAudit(ctx, actorUserID, "space.settlement_confirmed", confirmed.ID)
	return confirmed, nil
}
