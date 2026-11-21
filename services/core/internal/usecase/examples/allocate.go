package examples

import (
	"context"
	"strconv"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/money"
)

// MoneyDTO represents a monetary value with minor units serialized as string per INV-7.
type MoneyDTO struct {
	AmountMinor string `json:"amount_minor" validate:"required"`
	Currency    string `json:"currency" validate:"required,oneof=IRR USD"`
}

// AllocateRequest defines input parameters for allocating money by integer ratios.
type AllocateRequest struct {
	Total  MoneyDTO `json:"total" validate:"required"`
	Ratios []int64  `json:"ratios" validate:"required,min=1,max=50,dive,gte=0"`
}

// AllocateResponse defines the output parts summing exactly to the total.
type AllocateResponse struct {
	Parts []MoneyDTO `json:"parts"`
}

// AllocateUseCase executes money allocation.
type AllocateUseCase interface {
	Execute(ctx context.Context, req AllocateRequest) (*AllocateResponse, error)
}

type allocateUseCaseImpl struct{}

// NewAllocateUseCase creates a new AllocateUseCase instance.
func NewAllocateUseCase() AllocateUseCase {
	return &allocateUseCaseImpl{}
}

func (u *allocateUseCaseImpl) Execute(ctx context.Context, req AllocateRequest) (*AllocateResponse, error) {
	// 1. Validate currency
	if req.Total.Currency != string(money.CurrencyIRR) && req.Total.Currency != string(money.CurrencyUSD) {
		return nil, exceptions.NewValidationError("invalid currency", exceptions.InvalidParam{
			Name:   "total.currency",
			Reason: "currency must be IRR or USD",
		})
	}

	// 2. Validate and parse amount minor
	amount, err := strconv.ParseInt(req.Total.AmountMinor, 10, 64)
	if err != nil {
		return nil, exceptions.NewValidationError("invalid amount", exceptions.InvalidParam{
			Name:   "total.amount_minor",
			Reason: "amount must be a valid integer string in minor units",
		})
	}

	m, err := money.New(amount, money.Currency(req.Total.Currency))
	if err != nil {
		return nil, exceptions.NewValidationError("invalid money object", exceptions.InvalidParam{
			Name:   "total",
			Reason: err.Error(),
		})
	}

	// 3. Validate ratios
	if len(req.Ratios) == 0 {
		return nil, exceptions.NewValidationError("ratios cannot be empty", exceptions.InvalidParam{
			Name:   "ratios",
			Reason: "at least one ratio is required",
		})
	}

	var hasPositive bool
	for _, r := range req.Ratios {
		if r < 0 {
			return nil, exceptions.NewValidationError("negative ratio", exceptions.InvalidParam{
				Name:   "ratios",
				Reason: "ratios must be non-negative",
			})
		}
		if r > 0 {
			hasPositive = true
		}
	}
	if !hasPositive {
		return nil, exceptions.NewValidationError("all zero ratios", exceptions.InvalidParam{
			Name:   "ratios",
			Reason: "at least one ratio must be greater than zero",
		})
	}

	// 4. Allocate using money kernel largest-remainder algorithm
	parts, err := m.Allocate(req.Ratios)
	if err != nil {
		return nil, exceptions.NewValidationError("allocation failed", exceptions.InvalidParam{
			Name:   "ratios",
			Reason: err.Error(),
		})
	}

	// 5. Convert parts to response DTOs
	responseParts := make([]MoneyDTO, len(parts))
	for i, part := range parts {
		responseParts[i] = MoneyDTO{
			AmountMinor: strconv.FormatInt(part.Amount(), 10),
			Currency:    string(part.Currency()),
		}
	}

	return &AllocateResponse{Parts: responseParts}, nil
}
