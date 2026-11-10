package money

import (
	"errors"
	"math"
	"sort"
)

var (
	ErrInvalidAllocation = errors.New("invalid allocation ratios")
)

// RoundBankers performs round-half-to-even (banker's rounding) on a float64.
func RoundBankers(val float64) int64 {
	return int64(math.RoundToEven(val))
}

// TomanTruncate rounds down towards zero to the nearest 10 Rials per FR-036.
func TomanTruncate(rials int64) int64 {
	return (rials / 10) * 10
}

type remainderEntry struct {
	index     int
	remainder int64
}

// Allocate splits a Money amount across proportions using the largest-remainder method,
// ensuring the sum of parts exactly equals the total amount.
func Allocate[T ~int | ~int64](total Money, ratios []T) ([]Money, error) {
	if len(ratios) == 0 {
		return nil, ErrInvalidAllocation
	}
	var totalWeight int64
	for _, r := range ratios {
		if r < 0 {
			return nil, ErrInvalidAllocation
		}
		totalWeight += int64(r)
	}
	if totalWeight <= 0 {
		return nil, ErrInvalidAllocation
	}

	totalAmount := total.amount
	isNegative := totalAmount < 0
	absAmount := totalAmount
	if isNegative {
		absAmount = -absAmount
	}

	results := make([]int64, len(ratios))
	remainders := make([]remainderEntry, len(ratios))
	var allocatedSum int64

	for i, r := range ratios {
		weight := int64(r)
		share := (absAmount * weight) / totalWeight
		results[i] = share
		allocatedSum += share
		remainders[i] = remainderEntry{
			index:     i,
			remainder: (absAmount * weight) % totalWeight,
		}
	}

	unassigned := absAmount - allocatedSum

	// Sort remainders descending, breaking ties by index
	sort.SliceStable(remainders, func(i, j int) bool {
		if remainders[i].remainder == remainders[j].remainder {
			return remainders[i].index < remainders[j].index
		}
		return remainders[i].remainder > remainders[j].remainder
	})

	for i := 0; int64(i) < unassigned; i++ {
		results[remainders[i].index]++
	}

	parts := make([]Money, len(ratios))
	for i, val := range results {
		if isNegative {
			val = -val
		}
		parts[i] = Money{amount: val, currency: total.currency}
	}
	return parts, nil
}

// Allocate splits this Money instance across proportions using the largest-remainder method.
func (m Money) Allocate(ratios []int64) ([]Money, error) {
	return Allocate(m, ratios)
}
