package spaces

import (
	"context"
	"sort"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// BalanceStore abstracts the single-SQL-aggregate balance query on SpaceRepository.
type BalanceStore interface {
	ComputeMemberBalances(ctx context.Context, spaceID uuidv7.UUID) (map[uuidv7.UUID]int64, error)
}

// BalanceService computes net member balances and minimal settlement plans for a space.
type BalanceService struct {
	store BalanceStore
}

// NewBalanceService constructs a BalanceService.
func NewBalanceService(store BalanceStore) *BalanceService {
	return &BalanceService{store: store}
}

// ComputeBalances returns deterministic member balances in Rials (int64) and verifies they sum to zero.
func (s *BalanceService) ComputeBalances(ctx context.Context, spaceID uuidv7.UUID) ([]MemberBalance, error) {
	raw, err := s.store.ComputeMemberBalances(ctx, spaceID)
	if err != nil {
		return nil, err
	}
	out := make([]MemberBalance, 0, len(raw))
	var sum int64
	for id, bal := range raw {
		sum += bal
		out = append(out, MemberBalance{MemberID: id, Balance: bal})
	}
	if sum != 0 {
		return nil, ErrUnbalancedLedger
	}
	sort.Slice(out, func(i, j int) bool {
		return out[i].MemberID.String() < out[j].MemberID.String()
	})
	return out, nil
}

// SettlementPlan computes both member balances and the greedy <= n-1 settlement plan.
func (s *BalanceService) SettlementPlan(ctx context.Context, spaceID uuidv7.UUID) ([]MemberBalance, []SettlementTransfer, error) {
	balances, err := s.ComputeBalances(ctx, spaceID)
	if err != nil {
		return nil, nil, err
	}
	plan, err := ComputeSettlementPlan(balances)
	if err != nil {
		return nil, nil, err
	}
	return balances, plan, nil
}
