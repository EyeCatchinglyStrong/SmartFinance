package postgres

import (
	"context"
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type spaceRepository struct {
	db *gorm.DB
}

func NewSpaceRepository(db *gorm.DB) postgres.SpaceRepository {
	return &spaceRepository{db: db}
}

func (r *spaceRepository) CreateSpace(ctx context.Context, space *entities.Space, owner *entities.SpaceMember) error {
	if err := space.Validate(); err != nil {
		return err
	}
	return r.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		sm := toSpaceModel(space)
		if sm.ID == uuid.Nil {
			sm.ID = uuidv7.New().ToGoogleUUID()
		}
		if err := tx.Create(sm).Error; err != nil {
			return err
		}
		space.ID = uuidv7.FromGoogleUUID(sm.ID)
		space.CreatedAt = sm.CreatedAt
		space.UpdatedAt = sm.UpdatedAt

		if owner != nil {
			owner.SpaceID = space.ID
			if err := owner.Validate(); err != nil {
				return err
			}
			mm := toSpaceMemberModel(owner)
			if mm.ID == uuid.Nil {
				mm.ID = uuidv7.New().ToGoogleUUID()
			}
			if err := tx.Create(mm).Error; err != nil {
				return err
			}
			owner.ID = uuidv7.FromGoogleUUID(mm.ID)
			owner.JoinedAt = mm.JoinedAt
		}
		return nil
	})
}

func (r *spaceRepository) GetSpaceByID(ctx context.Context, id uuidv7.UUID) (*entities.Space, error) {
	var m SpaceModel
	if err := r.db.WithContext(ctx).Where("id = ? AND deleted_at IS NULL", id.ToGoogleUUID()).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toSpaceDomain(&m), nil
}

func (r *spaceRepository) GetSpaceByInviteCodeHMAC(ctx context.Context, hmac []byte) (*entities.Space, error) {
	var m SpaceModel
	if err := r.db.WithContext(ctx).Where("invite_code_hmac = ? AND deleted_at IS NULL", hmac).First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toSpaceDomain(&m), nil
}

func (r *spaceRepository) ListSpacesForUser(ctx context.Context, userID uuidv7.UUID) ([]*entities.Space, error) {
	var models []SpaceModel
	err := r.db.WithContext(ctx).
		Joins("JOIN core.space_members sm ON sm.space_id = core.spaces.id").
		Where("sm.user_id = ? AND sm.left_at IS NULL AND core.spaces.deleted_at IS NULL", userID.ToGoogleUUID()).
		Order("core.spaces.created_at DESC").
		Find(&models).Error
	if err != nil {
		return nil, err
	}
	out := make([]*entities.Space, len(models))
	for i := range models {
		out[i] = toSpaceDomain(&models[i])
	}
	return out, nil
}

func (r *spaceRepository) UpdateSpace(ctx context.Context, space *entities.Space) error {
	if err := space.Validate(); err != nil {
		return err
	}
	space.UpdatedAt = time.Now()
	m := toSpaceModel(space)
	return r.db.WithContext(ctx).Save(m).Error
}

func (r *spaceRepository) SoftDeleteSpace(ctx context.Context, id uuidv7.UUID) error {
	now := time.Now()
	res := r.db.WithContext(ctx).Model(&SpaceModel{}).
		Where("id = ? AND deleted_at IS NULL", id.ToGoogleUUID()).
		Updates(map[string]any{"deleted_at": &now, "updated_at": now})
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return postgres.ErrNotFound
	}
	return nil
}

func (r *spaceRepository) AddMember(ctx context.Context, member *entities.SpaceMember) error {
	if err := member.Validate(); err != nil {
		return err
	}
	count, err := r.CountActiveMembers(ctx, member.SpaceID)
	if err != nil {
		return err
	}
	if err := entities.CanAddSpaceMember(count); err != nil {
		return err
	}
	m := toSpaceMemberModel(member)
	if m.ID == uuid.Nil {
		m.ID = uuidv7.New().ToGoogleUUID()
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	member.ID = uuidv7.FromGoogleUUID(m.ID)
	member.JoinedAt = m.JoinedAt
	return nil
}

func (r *spaceRepository) GetMemberByID(ctx context.Context, spaceID, memberID uuidv7.UUID) (*entities.SpaceMember, error) {
	var m SpaceMemberModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ? AND id = ?", spaceID.ToGoogleUUID(), memberID.ToGoogleUUID()).
		First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toSpaceMemberDomain(&m), nil
}

func (r *spaceRepository) GetMemberByUserID(ctx context.Context, spaceID, userID uuidv7.UUID) (*entities.SpaceMember, error) {
	var m SpaceMemberModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ? AND user_id = ? AND left_at IS NULL", spaceID.ToGoogleUUID(), userID.ToGoogleUUID()).
		First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toSpaceMemberDomain(&m), nil
}

func (r *spaceRepository) ListActiveMembers(ctx context.Context, spaceID uuidv7.UUID) ([]*entities.SpaceMember, error) {
	var models []SpaceMemberModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ? AND left_at IS NULL", spaceID.ToGoogleUUID()).
		Order("joined_at ASC").
		Find(&models).Error; err != nil {
		return nil, err
	}
	out := make([]*entities.SpaceMember, len(models))
	for i := range models {
		out[i] = toSpaceMemberDomain(&models[i])
	}
	return out, nil
}

func (r *spaceRepository) CountActiveMembers(ctx context.Context, spaceID uuidv7.UUID) (int, error) {
	var count int64
	if err := r.db.WithContext(ctx).Model(&SpaceMemberModel{}).
		Where("space_id = ? AND left_at IS NULL", spaceID.ToGoogleUUID()).
		Count(&count).Error; err != nil {
		return 0, err
	}
	return int(count), nil
}

func (r *spaceRepository) UpdateMember(ctx context.Context, member *entities.SpaceMember) error {
	if err := member.Validate(); err != nil {
		return err
	}
	m := toSpaceMemberModel(member)
	return r.db.WithContext(ctx).Save(m).Error
}

func (r *spaceRepository) CreateExpense(ctx context.Context, expense *entities.SpaceExpense) error {
	if err := expense.Validate(); err != nil {
		return err
	}
	return r.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		expID := expense.ID.ToGoogleUUID()
		if expID == uuid.Nil {
			expID = uuidv7.New().ToGoogleUUID()
		}
		occ := expense.OccurredAt
		if occ.IsZero() {
			occ = time.Now()
		}
		em := &SpaceExpenseModel{
			ID:                expID,
			SpaceID:           expense.SpaceID.ToGoogleUUID(),
			PaidByMemberID:    expense.PaidByMemberID.ToGoogleUUID(),
			CreatedByMemberID: expense.CreatedByMemberID.ToGoogleUUID(),
			TotalAmountMinor:  expense.TotalAmountMinor,
			Currency:          expense.Currency,
			DescriptionEnc:    expense.DescriptionEnc,
			SplitType:         string(expense.SplitType),
			OccurredAt:        occ,
		}
		if err := tx.Create(em).Error; err != nil {
			return err
		}
		shareModels := make([]SpaceExpenseShareModel, len(expense.Shares))
		for i, sh := range expense.Shares {
			shareModels[i] = SpaceExpenseShareModel{
				ExpenseID:   em.ID,
				MemberID:    sh.MemberID.ToGoogleUUID(),
				AmountMinor: sh.AmountMinor,
				PercentBP:   sh.PercentBP,
			}
		}
		if err := tx.Create(&shareModels).Error; err != nil {
			return err
		}
		expense.ID = uuidv7.FromGoogleUUID(em.ID)
		expense.CreatedAt = em.CreatedAt
		expense.OccurredAt = em.OccurredAt
		for i := range expense.Shares {
			expense.Shares[i].ExpenseID = expense.ID
		}
		return nil
	})
}

func (r *spaceRepository) GetExpenseByID(ctx context.Context, spaceID, expenseID uuidv7.UUID) (*entities.SpaceExpense, error) {
	var em SpaceExpenseModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ? AND id = ? AND deleted_at IS NULL", spaceID.ToGoogleUUID(), expenseID.ToGoogleUUID()).
		First(&em).Error; err != nil {
		return nil, notFound(err)
	}
	var shares []SpaceExpenseShareModel
	if err := r.db.WithContext(ctx).Where("expense_id = ?", em.ID).Find(&shares).Error; err != nil {
		return nil, err
	}
	return toSpaceExpenseDomain(&em, shares), nil
}

func (r *spaceRepository) ListExpenses(
	ctx context.Context,
	spaceID uuidv7.UUID,
	limit int,
	cursorOccurredAt *time.Time,
	cursorID *uuidv7.UUID,
) ([]*entities.SpaceExpense, error) {
	if limit <= 0 || limit > 100 {
		limit = 20
	}
	q := r.db.WithContext(ctx).Where("space_id = ? AND deleted_at IS NULL", spaceID.ToGoogleUUID())
	if cursorOccurredAt != nil && cursorID != nil {
		q = q.Where("(occurred_at < ?) OR (occurred_at = ? AND id > ?)", *cursorOccurredAt, *cursorOccurredAt, cursorID.ToGoogleUUID())
	}
	var models []SpaceExpenseModel
	if err := q.Order("occurred_at DESC, id ASC").Limit(limit).Find(&models).Error; err != nil {
		return nil, err
	}
	if len(models) == 0 {
		return []*entities.SpaceExpense{}, nil
	}
	ids := make([]uuid.UUID, len(models))
	for i := range models {
		ids[i] = models[i].ID
	}
	var allShares []SpaceExpenseShareModel
	if err := r.db.WithContext(ctx).Where("expense_id IN ?", ids).Find(&allShares).Error; err != nil {
		return nil, err
	}
	byExp := make(map[uuid.UUID][]SpaceExpenseShareModel, len(models))
	for _, sh := range allShares {
		byExp[sh.ExpenseID] = append(byExp[sh.ExpenseID], sh)
	}
	out := make([]*entities.SpaceExpense, len(models))
	for i := range models {
		out[i] = toSpaceExpenseDomain(&models[i], byExp[models[i].ID])
	}
	return out, nil
}

func (r *spaceRepository) SoftDeleteExpense(ctx context.Context, spaceID, expenseID uuidv7.UUID) error {
	now := time.Now()
	res := r.db.WithContext(ctx).Model(&SpaceExpenseModel{}).
		Where("space_id = ? AND id = ? AND deleted_at IS NULL", spaceID.ToGoogleUUID(), expenseID.ToGoogleUUID()).
		Update("deleted_at", &now)
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return postgres.ErrNotFound
	}
	return nil
}

func (r *spaceRepository) CreateSettlement(ctx context.Context, settlement *entities.Settlement) error {
	if settlement.Status == "" {
		settlement.Status = entities.SettlementStatusPending
	}
	if settlement.Currency == "" {
		settlement.Currency = entities.SpaceCurrencyIRR
	}
	if err := settlement.Validate(); err != nil {
		return err
	}
	id := settlement.ID.ToGoogleUUID()
	if id == uuid.Nil {
		id = uuidv7.New().ToGoogleUUID()
	}
	m := &SpaceSettlementModel{
		ID:                id,
		SpaceID:           settlement.SpaceID.ToGoogleUUID(),
		FromMemberID:      settlement.FromMemberID.ToGoogleUUID(),
		ToMemberID:        settlement.ToMemberID.ToGoogleUUID(),
		AmountMinor:       settlement.AmountMinor,
		Currency:          settlement.Currency,
		Method:            settlement.Method,
		Status:            string(settlement.Status),
		CreatedByMemberID: settlement.CreatedByMemberID.ToGoogleUUID(),
		ConfirmedAt:       settlement.ConfirmedAt,
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	settlement.ID = uuidv7.FromGoogleUUID(m.ID)
	settlement.CreatedAt = m.CreatedAt
	return nil
}

func (r *spaceRepository) GetSettlementByID(ctx context.Context, spaceID, settlementID uuidv7.UUID) (*entities.Settlement, error) {
	var m SpaceSettlementModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ? AND id = ?", spaceID.ToGoogleUUID(), settlementID.ToGoogleUUID()).
		First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return toSpaceSettlementDomain(&m), nil
}

func (r *spaceRepository) ListSettlements(ctx context.Context, spaceID uuidv7.UUID) ([]*entities.Settlement, error) {
	var models []SpaceSettlementModel
	if err := r.db.WithContext(ctx).
		Where("space_id = ?", spaceID.ToGoogleUUID()).
		Order("created_at DESC").
		Find(&models).Error; err != nil {
		return nil, err
	}
	out := make([]*entities.Settlement, len(models))
	for i := range models {
		out[i] = toSpaceSettlementDomain(&models[i])
	}
	return out, nil
}

func (r *spaceRepository) ConfirmSettlement(ctx context.Context, spaceID, settlementID uuidv7.UUID, confirmedAt time.Time) (*entities.Settlement, error) {
	res := r.db.WithContext(ctx).Model(&SpaceSettlementModel{}).
		Where("space_id = ? AND id = ? AND status = ?", spaceID.ToGoogleUUID(), settlementID.ToGoogleUUID(), string(entities.SettlementStatusPending)).
		Updates(map[string]any{
			"status":       string(entities.SettlementStatusConfirmed),
			"confirmed_at": &confirmedAt,
		})
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected == 0 {
		return nil, postgres.ErrNotFound
	}
	return r.GetSettlementByID(ctx, spaceID, settlementID)
}

func (r *spaceRepository) CancelSettlement(ctx context.Context, spaceID, settlementID uuidv7.UUID) error {
	res := r.db.WithContext(ctx).Model(&SpaceSettlementModel{}).
		Where("space_id = ? AND id = ? AND status = ?", spaceID.ToGoogleUUID(), settlementID.ToGoogleUUID(), string(entities.SettlementStatusPending)).
		Update("status", string(entities.SettlementStatusCancelled))
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return postgres.ErrNotFound
	}
	return nil
}

type memberBalanceRow struct {
	MemberID uuid.UUID `gorm:"column:member_id"`
	Balance  int64     `gorm:"column:balance"`
}

func (r *spaceRepository) ComputeMemberBalances(ctx context.Context, spaceID uuidv7.UUID) (map[uuidv7.UUID]int64, error) {
	const query = `
		WITH paid AS (
			SELECT paid_by_member_id AS member_id, SUM(total_amount_minor) AS amt
			FROM core.space_expenses
			WHERE space_id = ? AND deleted_at IS NULL
			GROUP BY paid_by_member_id
		),
		owed AS (
			SELECT s.member_id, SUM(s.amount_minor) AS amt
			FROM core.space_expense_shares s
			JOIN core.space_expenses e ON e.id = s.expense_id
			WHERE e.space_id = ? AND e.deleted_at IS NULL
			GROUP BY s.member_id
		),
		settled_out AS (
			SELECT from_member_id AS member_id, SUM(amount_minor) AS amt
			FROM core.space_settlements
			WHERE space_id = ? AND status = 'confirmed'
			GROUP BY from_member_id
		),
		settled_in AS (
			SELECT to_member_id AS member_id, SUM(amount_minor) AS amt
			FROM core.space_settlements
			WHERE space_id = ? AND status = 'confirmed'
			GROUP BY to_member_id
		)
		SELECT m.id AS member_id,
			(COALESCE(p.amt, 0) - COALESCE(o.amt, 0) + COALESCE(so.amt, 0) - COALESCE(si.amt, 0))::bigint AS balance
		FROM core.space_members m
		LEFT JOIN paid p ON p.member_id = m.id
		LEFT JOIN owed o ON o.member_id = m.id
		LEFT JOIN settled_out so ON so.member_id = m.id
		LEFT JOIN settled_in si ON si.member_id = m.id
		WHERE m.space_id = ? AND m.left_at IS NULL
	`
	sid := spaceID.ToGoogleUUID()
	var rows []memberBalanceRow
	if err := r.db.WithContext(ctx).Raw(query, sid, sid, sid, sid, sid).Scan(&rows).Error; err != nil {
		return nil, err
	}
	out := make(map[uuidv7.UUID]int64, len(rows))
	for _, row := range rows {
		out[uuidv7.FromGoogleUUID(row.MemberID)] = row.Balance
	}
	return out, nil
}
