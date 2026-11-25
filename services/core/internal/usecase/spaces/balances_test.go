package spaces

import (
	"context"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type stubBalanceStore struct {
	balances map[uuidv7.UUID]int64
	err      error
}

func (s stubBalanceStore) ComputeMemberBalances(_ context.Context, _ uuidv7.UUID) (map[uuidv7.UUID]int64, error) {
	if s.err != nil {
		return nil, s.err
	}
	return s.balances, nil
}

func TestBalanceService_ComputeAndPlan(t *testing.T) {
	m1, m2, m3 := uuidv7.New(), uuidv7.New(), uuidv7.New()
	svc := NewBalanceService(stubBalanceStore{
		balances: map[uuidv7.UUID]int64{
			m1: 30000,
			m2: -10000,
			m3: -20000,
		},
	})

	bal, plan, err := svc.SettlementPlan(context.Background(), uuidv7.New())
	if err != nil {
		t.Fatalf("SettlementPlan: %v", err)
	}
	if len(bal) != 3 {
		t.Fatalf("expected 3 balances, got %d", len(bal))
	}
	var sum int64
	for _, b := range bal {
		sum += b.Balance
	}
	if sum != 0 {
		t.Fatalf("expected sum 0, got %d", sum)
	}
	if len(plan) != 2 {
		t.Fatalf("expected 2 transfers, got %d", len(plan))
	}
}

func TestBalanceService_UnbalancedReturnsError(t *testing.T) {
	m1 := uuidv7.New()
	svc := NewBalanceService(stubBalanceStore{
		balances: map[uuidv7.UUID]int64{m1: 100},
	})
	if _, err := svc.ComputeBalances(context.Background(), uuidv7.New()); !errors.Is(err, ErrUnbalancedLedger) {
		t.Fatalf("expected ErrUnbalancedLedger, got %v", err)
	}
}
