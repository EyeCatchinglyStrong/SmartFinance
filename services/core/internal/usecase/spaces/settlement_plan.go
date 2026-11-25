package spaces

import (
	"errors"
	"sort"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// ErrUnbalancedLedger is returned when member balances do not sum to zero.
var ErrUnbalancedLedger = errors.New("member balances do not sum to zero")

// MemberBalance represents a space member's net balance in Rials (int64).
// Positive = owed money (creditor); Negative = owes money (debtor).
type MemberBalance struct {
	MemberID uuidv7.UUID
	Balance  int64
}

// SettlementTransfer is a single suggested payment from a debtor to a creditor.
type SettlementTransfer struct {
	FromMemberID uuidv7.UUID
	ToMemberID   uuidv7.UUID
	AmountMinor  int64
}

// ComputeSettlementPlan computes a greedy minimum-transfer settlement plan in ≤ n-1
// transfers, sorting creditors and debtors by absolute balance descending (ties by
// member ID) per 013 research R3.
func ComputeSettlementPlan(balances []MemberBalance) ([]SettlementTransfer, error) {
	var sum int64
	var creditors, debtors []MemberBalance
	for _, b := range balances {
		sum += b.Balance
		if b.Balance > 0 {
			creditors = append(creditors, b)
		} else if b.Balance < 0 {
			debtors = append(debtors, MemberBalance{MemberID: b.MemberID, Balance: -b.Balance})
		}
	}
	if sum != 0 {
		return nil, ErrUnbalancedLedger
	}

	sortByAmountDescID := func(s []MemberBalance) {
		sort.Slice(s, func(i, j int) bool {
			if s[i].Balance != s[j].Balance {
				return s[i].Balance > s[j].Balance
			}
			return s[i].MemberID.String() < s[j].MemberID.String()
		})
	}
	sortByAmountDescID(creditors)
	sortByAmountDescID(debtors)

	var plan []SettlementTransfer
	ci, di := 0, 0
	for ci < len(creditors) && di < len(debtors) {
		amt := creditors[ci].Balance
		if debtors[di].Balance < amt {
			amt = debtors[di].Balance
		}
		if amt > 0 {
			plan = append(plan, SettlementTransfer{
				FromMemberID: debtors[di].MemberID,
				ToMemberID:   creditors[ci].MemberID,
				AmountMinor:  amt,
			})
		}
		creditors[ci].Balance -= amt
		debtors[di].Balance -= amt
		if creditors[ci].Balance == 0 {
			ci++
		}
		if debtors[di].Balance == 0 {
			di++
		}
	}
	return plan, nil
}
