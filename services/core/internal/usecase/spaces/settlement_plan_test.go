package spaces_test

import (
	"math/rand/v2"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/spaces"
)

func TestComputeSettlementPlan_Property1000RandomVectors(t *testing.T) {
	rng := rand.New(rand.NewPCG(42, 99))

	for iter := 0; iter < 1000; iter++ {
		n := rng.IntN(19) + 2 // 2..20 members
		ids := make([]uuidv7.UUID, n)
		bals := make([]int64, n)
		var sum int64
		for i := 0; i < n-1; i++ {
			ids[i] = uuidv7.New()
			v := int64(rng.IntN(2_000_000)) - 1_000_000
			bals[i] = v
			sum += v
		}
		ids[n-1] = uuidv7.New()
		bals[n-1] = -sum

		input := make([]spaces.MemberBalance, n)
		net := make(map[string]int64, n)
		for i := 0; i < n; i++ {
			input[i] = spaces.MemberBalance{MemberID: ids[i], Balance: bals[i]}
			net[ids[i].String()] = bals[i]
		}

		plan, err := spaces.ComputeSettlementPlan(input)
		if err != nil {
			t.Fatalf("iter %d: unexpected error: %v", iter, err)
		}
		if len(plan) > n-1 {
			t.Fatalf("iter %d: expected <= %d transfers, got %d", iter, n-1, len(plan))
		}
		for _, tr := range plan {
			if tr.AmountMinor <= 0 {
				t.Fatalf("iter %d: non-positive transfer %d", iter, tr.AmountMinor)
			}
			net[tr.FromMemberID.String()] += tr.AmountMinor
			net[tr.ToMemberID.String()] -= tr.AmountMinor
		}
		for id, rem := range net {
			if rem != 0 {
				t.Fatalf("iter %d: member %s residual balance %d != 0", iter, id, rem)
			}
		}
	}
}
