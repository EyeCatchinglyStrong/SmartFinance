package money

import (
	"errors"
	"math"
	"math/big"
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
	remainder *big.Int
}

// Allocate splits a Money amount across proportions using the largest-remainder method,
// ensuring the sum of parts exactly equals the total amount.
func Allocate[T ~int | ~int64](total Money, ratios []T) ([]Money, error) {
	if len(ratios) == 0 {
		return nil, ErrInvalidAllocation
	}
	totalWeight := new(big.Int)
	for _, r := range ratios {
		if r < 0 {
			return nil, ErrInvalidAllocation
		}
		totalWeight.Add(totalWeight, big.NewInt(int64(r)))
	}
	if totalWeight.Sign() <= 0 {
		return nil, ErrInvalidAllocation
	}

	totalAmount := total.amount
	isNegative := totalAmount < 0
	absAmount := new(big.Int).Abs(big.NewInt(totalAmount))

	results := make([]uint64, len(ratios))
	remainders := make([]remainderEntry, len(ratios))
	var allocatedSum uint64

	prod := new(big.Int)
	weightBig := new(big.Int)
	for i, r := range ratios {
		weightBig.SetInt64(int64(r))
		prod.Mul(absAmount, weightBig)
		share, rem := new(big.Int).QuoRem(prod, totalWeight, new(big.Int))
		shareU := share.Uint64()
		results[i] = shareU
		allocatedSum += shareU
		remainders[i] = remainderEntry{
			index:     i,
			remainder: rem,
		}
	}

	unassigned := absAmount.Uint64() - allocatedSum

	// Sort remainders descending, breaking ties by index
	sort.SliceStable(remainders, func(i, j int) bool {
		cmp := remainders[i].remainder.Cmp(remainders[j].remainder)
		if cmp == 0 {
			return remainders[i].index < remainders[j].index
		}
		return cmp > 0
	})

	for i := uint64(0); i < unassigned; i++ {
		results[remainders[i].index]++
	}

	parts := make([]Money, len(ratios))
	for i, val := range results {
		var signed int64
		if isNegative {
			if val == uint64(1)<<63 {
				signed = math.MinInt64
			} else {
				signed = -int64(val)
			}
		} else {
			signed = int64(val)
		}
		parts[i] = Money{amount: signed, currency: total.currency}
	}
	return parts, nil
}

// Allocate splits this Money instance across proportions using the largest-remainder method.
func (m Money) Allocate(ratios []int64) ([]Money, error) {
	return Allocate(m, ratios)
}
