package postgres

import (
	"time"

	"github.com/google/uuid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// SpaceModel represents core.spaces.
type SpaceModel struct {
	ID              uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	NameEnc         []byte     `gorm:"column:name_enc;not null"`
	DEKWrapped      []byte     `gorm:"column:dek_wrapped;not null"`
	KEKID           string     `gorm:"column:kek_id;not null"`
	InviteCodeHMAC  []byte     `gorm:"column:invite_code_hmac;unique"`
	InviteExpiresAt *time.Time `gorm:"column:invite_expires_at"`
	Currency        string     `gorm:"column:currency;not null;default:'IRR'"`
	CreatedBy       *uuid.UUID `gorm:"column:created_by"`
	CreatedAt       time.Time  `gorm:"column:created_at;not null;default:now()"`
	UpdatedAt       time.Time  `gorm:"column:updated_at;not null;default:now()"`
	DeletedAt       *time.Time `gorm:"column:deleted_at"`
}

func (SpaceModel) TableName() string { return "core.spaces" }

func toSpaceDomain(m *SpaceModel) *entities.Space {
	if m == nil {
		return nil
	}
	var createdBy *uuidv7.UUID
	if m.CreatedBy != nil {
		id := uuidv7.FromGoogleUUID(*m.CreatedBy)
		createdBy = &id
	}
	return &entities.Space{
		ID:              uuidv7.FromGoogleUUID(m.ID),
		NameEnc:         m.NameEnc,
		DEKWrapped:      m.DEKWrapped,
		KEKID:           m.KEKID,
		InviteCodeHMAC:  m.InviteCodeHMAC,
		InviteExpiresAt: m.InviteExpiresAt,
		Currency:        m.Currency,
		CreatedBy:       createdBy,
		CreatedAt:       m.CreatedAt,
		UpdatedAt:       m.UpdatedAt,
		DeletedAt:       m.DeletedAt,
	}
}

func toSpaceModel(e *entities.Space) *SpaceModel {
	if e == nil {
		return nil
	}
	var createdBy *uuid.UUID
	if e.CreatedBy != nil {
		id := e.CreatedBy.ToGoogleUUID()
		createdBy = &id
	}
	currency := e.Currency
	if currency == "" {
		currency = entities.SpaceCurrencyIRR
	}
	return &SpaceModel{
		ID:              e.ID.ToGoogleUUID(),
		NameEnc:         e.NameEnc,
		DEKWrapped:      e.DEKWrapped,
		KEKID:           e.KEKID,
		InviteCodeHMAC:  e.InviteCodeHMAC,
		InviteExpiresAt: e.InviteExpiresAt,
		Currency:        currency,
		CreatedBy:       createdBy,
		CreatedAt:       e.CreatedAt,
		UpdatedAt:       e.UpdatedAt,
		DeletedAt:       e.DeletedAt,
	}
}

// SpaceMemberModel represents core.space_members.
type SpaceMemberModel struct {
	ID          uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	SpaceID     uuid.UUID  `gorm:"column:space_id;not null"`
	UserID      *uuid.UUID `gorm:"column:user_id"`
	NicknameEnc []byte     `gorm:"column:nickname_enc"`
	Role        string     `gorm:"column:role;not null"`
	Kind        string     `gorm:"column:kind;not null"`
	JoinedAt    time.Time  `gorm:"column:joined_at;not null;default:now()"`
	LeftAt      *time.Time `gorm:"column:left_at"`
}

func (SpaceMemberModel) TableName() string { return "core.space_members" }

func toSpaceMemberDomain(m *SpaceMemberModel) *entities.SpaceMember {
	if m == nil {
		return nil
	}
	var uid *uuidv7.UUID
	if m.UserID != nil {
		id := uuidv7.FromGoogleUUID(*m.UserID)
		uid = &id
	}
	return &entities.SpaceMember{
		ID:          uuidv7.FromGoogleUUID(m.ID),
		SpaceID:     uuidv7.FromGoogleUUID(m.SpaceID),
		UserID:      uid,
		NicknameEnc: m.NicknameEnc,
		Role:        entities.SpaceRole(m.Role),
		Kind:        entities.SpaceMemberKind(m.Kind),
		JoinedAt:    m.JoinedAt,
		LeftAt:      m.LeftAt,
	}
}

func toSpaceMemberModel(e *entities.SpaceMember) *SpaceMemberModel {
	if e == nil {
		return nil
	}
	var uid *uuid.UUID
	if e.UserID != nil {
		id := e.UserID.ToGoogleUUID()
		uid = &id
	}
	return &SpaceMemberModel{
		ID:          e.ID.ToGoogleUUID(),
		SpaceID:     e.SpaceID.ToGoogleUUID(),
		UserID:      uid,
		NicknameEnc: e.NicknameEnc,
		Role:        string(e.Role),
		Kind:        string(e.Kind),
		JoinedAt:    e.JoinedAt,
		LeftAt:      e.LeftAt,
	}
}

// SpaceExpenseModel represents core.space_expenses.
type SpaceExpenseModel struct {
	ID                uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	SpaceID           uuid.UUID  `gorm:"column:space_id;not null"`
	PaidByMemberID    uuid.UUID  `gorm:"column:paid_by_member_id;not null"`
	CreatedByMemberID uuid.UUID  `gorm:"column:created_by_member_id;not null"`
	TotalAmountMinor  int64      `gorm:"column:total_amount_minor;not null"`
	Currency          string     `gorm:"column:currency;not null;default:'IRR'"`
	DescriptionEnc    []byte     `gorm:"column:description_enc;not null"`
	SplitType         string     `gorm:"column:split_type;not null"`
	OccurredAt        time.Time  `gorm:"column:occurred_at;not null;default:now()"`
	CreatedAt         time.Time  `gorm:"column:created_at;not null;default:now()"`
	DeletedAt         *time.Time `gorm:"column:deleted_at"`
}

func (SpaceExpenseModel) TableName() string { return "core.space_expenses" }

// SpaceExpenseShareModel represents core.space_expense_shares.
type SpaceExpenseShareModel struct {
	ExpenseID   uuid.UUID `gorm:"column:expense_id;primaryKey"`
	MemberID    uuid.UUID `gorm:"column:member_id;primaryKey"`
	AmountMinor int64     `gorm:"column:amount_minor;not null"`
	PercentBP   *int      `gorm:"column:percent_bp"`
}

func (SpaceExpenseShareModel) TableName() string { return "core.space_expense_shares" }

func toSpaceExpenseDomain(m *SpaceExpenseModel, shares []SpaceExpenseShareModel) *entities.SpaceExpense {
	if m == nil {
		return nil
	}
	outShares := make([]entities.Share, 0, len(shares))
	for _, s := range shares {
		outShares = append(outShares, entities.Share{
			ExpenseID:   uuidv7.FromGoogleUUID(s.ExpenseID),
			MemberID:    uuidv7.FromGoogleUUID(s.MemberID),
			AmountMinor: s.AmountMinor,
			PercentBP:   s.PercentBP,
		})
	}
	return &entities.SpaceExpense{
		ID:                uuidv7.FromGoogleUUID(m.ID),
		SpaceID:           uuidv7.FromGoogleUUID(m.SpaceID),
		PaidByMemberID:    uuidv7.FromGoogleUUID(m.PaidByMemberID),
		CreatedByMemberID: uuidv7.FromGoogleUUID(m.CreatedByMemberID),
		TotalAmountMinor:  m.TotalAmountMinor,
		Currency:          m.Currency,
		DescriptionEnc:    m.DescriptionEnc,
		SplitType:         entities.SplitType(m.SplitType),
		OccurredAt:        m.OccurredAt,
		CreatedAt:         m.CreatedAt,
		DeletedAt:         m.DeletedAt,
		Shares:            outShares,
	}
}

// SpaceSettlementModel represents core.space_settlements.
type SpaceSettlementModel struct {
	ID                uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	SpaceID           uuid.UUID  `gorm:"column:space_id;not null"`
	FromMemberID      uuid.UUID  `gorm:"column:from_member_id;not null"`
	ToMemberID        uuid.UUID  `gorm:"column:to_member_id;not null"`
	AmountMinor       int64      `gorm:"column:amount_minor;not null"`
	Currency          string     `gorm:"column:currency;not null;default:'IRR'"`
	Method            *string    `gorm:"column:method"`
	Status            string     `gorm:"column:status;not null;default:'pending'"`
	CreatedByMemberID uuid.UUID  `gorm:"column:created_by_member_id;not null"`
	CreatedAt         time.Time  `gorm:"column:created_at;not null;default:now()"`
	ConfirmedAt       *time.Time `gorm:"column:confirmed_at"`
}

func (SpaceSettlementModel) TableName() string { return "core.space_settlements" }

func toSpaceSettlementDomain(m *SpaceSettlementModel) *entities.Settlement {
	if m == nil {
		return nil
	}
	return &entities.Settlement{
		ID:                uuidv7.FromGoogleUUID(m.ID),
		SpaceID:           uuidv7.FromGoogleUUID(m.SpaceID),
		FromMemberID:      uuidv7.FromGoogleUUID(m.FromMemberID),
		ToMemberID:        uuidv7.FromGoogleUUID(m.ToMemberID),
		AmountMinor:       m.AmountMinor,
		Currency:          m.Currency,
		Method:            m.Method,
		Status:            entities.SettlementStatus(m.Status),
		CreatedByMemberID: uuidv7.FromGoogleUUID(m.CreatedByMemberID),
		CreatedAt:         m.CreatedAt,
		ConfirmedAt:       m.ConfirmedAt,
	}
}
