package entities

import (
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	// MaxSpaceMembers caps active members per shared space (013 spec invariant).
	MaxSpaceMembers = 20
	// SpaceCurrencyIRR is the sole supported currency for shared spaces.
	SpaceCurrencyIRR = "IRR"
)

type SpaceRole string

const (
	SpaceRoleOwner  SpaceRole = "owner"
	SpaceRoleMember SpaceRole = "member"
)

type SpaceMemberKind string

const (
	SpaceMemberKindUser        SpaceMemberKind = "user"
	SpaceMemberKindPlaceholder SpaceMemberKind = "placeholder"
	SpaceMemberKindDeleted     SpaceMemberKind = "deleted"
)

type SplitType string

const (
	SplitTypeEqual   SplitType = "equal"
	SplitTypeExact   SplitType = "exact"
	SplitTypePercent SplitType = "percent"
)

type SettlementStatus string

const (
	SettlementStatusPending   SettlementStatus = "pending"
	SettlementStatusConfirmed SettlementStatus = "confirmed"
	SettlementStatusCancelled SettlementStatus = "cancelled"
)

var (
	ErrSpaceCurrencyInvalid    = errors.New("space currency must be IRR")
	ErrSpaceMemberLimitReached = errors.New("space active member limit (20) reached")
	ErrSpaceSharesSumMismatch  = errors.New("space expense shares sum must equal total_amount_minor")
	ErrSpaceExpenseInvalid     = errors.New("invalid space expense")
	ErrSpaceSettlementInvalid  = errors.New("invalid space settlement")
	ErrSpaceMemberInvalid      = errors.New("invalid space member")
)

// Space represents an encrypted shared expense space.
type Space struct {
	ID              uuidv7.UUID
	NameEnc         []byte
	DEKWrapped      []byte
	KEKID           string
	InviteCodeHMAC  []byte
	InviteExpiresAt *time.Time
	Currency        string
	CreatedBy       *uuidv7.UUID
	CreatedAt       time.Time
	UpdatedAt       time.Time
	DeletedAt       *time.Time
}

// Validate enforces Space invariants (IRR only, encrypted name & wrapped DEK).
func (s *Space) Validate() error {
	if s.Currency != SpaceCurrencyIRR {
		return ErrSpaceCurrencyInvalid
	}
	if len(s.NameEnc) == 0 {
		return errors.New("space name_enc is required")
	}
	if len(s.DEKWrapped) == 0 || s.KEKID == "" {
		return errors.New("space wrapped DEK and kek_id are required")
	}
	return nil
}

// CanAddSpaceMember enforces the <= 20 active members invariant.
func CanAddSpaceMember(activeMemberCount int) error {
	if activeMemberCount >= MaxSpaceMembers {
		return ErrSpaceMemberLimitReached
	}
	return nil
}

// SpaceMember represents a user or placeholder participant in a Space.
type SpaceMember struct {
	ID          uuidv7.UUID
	SpaceID     uuidv7.UUID
	UserID      *uuidv7.UUID
	NicknameEnc []byte
	Role        SpaceRole
	Kind        SpaceMemberKind
	JoinedAt    time.Time
	LeftAt      *time.Time
}

// Validate enforces SpaceMember role and kind invariants.
func (m *SpaceMember) Validate() error {
	switch m.Role {
	case SpaceRoleOwner, SpaceRoleMember:
	default:
		return fmt.Errorf("%w: unknown role %q", ErrSpaceMemberInvalid, m.Role)
	}
	switch m.Kind {
	case SpaceMemberKindUser:
		if m.UserID == nil {
			return fmt.Errorf("%w: user member requires user_id", ErrSpaceMemberInvalid)
		}
	case SpaceMemberKindPlaceholder:
		if m.UserID != nil {
			return fmt.Errorf("%w: placeholder member cannot have user_id", ErrSpaceMemberInvalid)
		}
	case SpaceMemberKindDeleted:
	default:
		return fmt.Errorf("%w: unknown kind %q", ErrSpaceMemberInvalid, m.Kind)
	}
	return nil
}

// Share represents one member's portion of a SpaceExpense in minor Rials.
type Share struct {
	ExpenseID   uuidv7.UUID
	MemberID    uuidv7.UUID
	AmountMinor int64
	PercentBP   *int
}

// SpaceExpense represents a shared expense recorded in a Space.
type SpaceExpense struct {
	ID                uuidv7.UUID
	SpaceID           uuidv7.UUID
	PaidByMemberID    uuidv7.UUID
	CreatedByMemberID uuidv7.UUID
	TotalAmountMinor  int64
	Currency          string
	DescriptionEnc    []byte
	SplitType         SplitType
	OccurredAt        time.Time
	CreatedAt         time.Time
	DeletedAt         *time.Time
	Shares            []Share
}

// Validate enforces SpaceExpense invariants (IRR only, positive total, shares sum, no duplicate members).
func (e *SpaceExpense) Validate() error {
	if e.Currency != SpaceCurrencyIRR {
		return ErrSpaceCurrencyInvalid
	}
	if e.TotalAmountMinor <= 0 {
		return fmt.Errorf("%w: total_amount_minor must be positive", ErrSpaceExpenseInvalid)
	}
	switch e.SplitType {
	case SplitTypeEqual, SplitTypeExact, SplitTypePercent:
	default:
		return fmt.Errorf("%w: unknown split_type %q", ErrSpaceExpenseInvalid, e.SplitType)
	}
	if len(e.Shares) == 0 {
		return fmt.Errorf("%w: at least one share is required", ErrSpaceExpenseInvalid)
	}
	seen := make(map[uuidv7.UUID]struct{}, len(e.Shares))
	var sum int64
	for _, sh := range e.Shares {
		if sh.AmountMinor < 0 {
			return fmt.Errorf("%w: share amount_minor must be non-negative", ErrSpaceExpenseInvalid)
		}
		if _, dup := seen[sh.MemberID]; dup {
			return fmt.Errorf("%w: duplicate share for member %s", ErrSpaceExpenseInvalid, sh.MemberID)
		}
		seen[sh.MemberID] = struct{}{}
		sum += sh.AmountMinor
	}
	if sum != e.TotalAmountMinor {
		return ErrSpaceSharesSumMismatch
	}
	return nil
}

// Settlement represents a payment between two SpaceMembers to settle balances.
type Settlement struct {
	ID                uuidv7.UUID
	SpaceID           uuidv7.UUID
	FromMemberID      uuidv7.UUID
	ToMemberID        uuidv7.UUID
	AmountMinor       int64
	Currency          string
	Method            *string
	Status            SettlementStatus
	CreatedByMemberID uuidv7.UUID
	CreatedAt         time.Time
	ConfirmedAt       *time.Time
}

// Validate enforces Settlement invariants (IRR only, positive amount, distinct members, valid status).
func (s *Settlement) Validate() error {
	if s.Currency != SpaceCurrencyIRR {
		return ErrSpaceCurrencyInvalid
	}
	if s.AmountMinor <= 0 {
		return fmt.Errorf("%w: amount_minor must be positive", ErrSpaceSettlementInvalid)
	}
	if s.FromMemberID == s.ToMemberID {
		return fmt.Errorf("%w: from_member_id and to_member_id must differ", ErrSpaceSettlementInvalid)
	}
	switch s.Status {
	case SettlementStatusPending, SettlementStatusConfirmed, SettlementStatusCancelled:
	default:
		return fmt.Errorf("%w: unknown status %q", ErrSpaceSettlementInvalid, s.Status)
	}
	return nil
}
