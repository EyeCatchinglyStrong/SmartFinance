package postgres

import (
	"context"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// SpaceRepository persists shared spaces, members, expenses, shares, and settlements.
type SpaceRepository interface {
	CreateSpace(ctx context.Context, space *entities.Space, owner *entities.SpaceMember) error
	GetSpaceByID(ctx context.Context, id uuidv7.UUID) (*entities.Space, error)
	GetSpaceByInviteCodeHMAC(ctx context.Context, hmac []byte) (*entities.Space, error)
	ListSpacesForUser(ctx context.Context, userID uuidv7.UUID) ([]*entities.Space, error)
	UpdateSpace(ctx context.Context, space *entities.Space) error
	SoftDeleteSpace(ctx context.Context, id uuidv7.UUID) error

	AddMember(ctx context.Context, member *entities.SpaceMember) error
	GetMemberByID(ctx context.Context, spaceID, memberID uuidv7.UUID) (*entities.SpaceMember, error)
	GetMemberByUserID(ctx context.Context, spaceID, userID uuidv7.UUID) (*entities.SpaceMember, error)
	ListActiveMembers(ctx context.Context, spaceID uuidv7.UUID) ([]*entities.SpaceMember, error)
	CountActiveMembers(ctx context.Context, spaceID uuidv7.UUID) (int, error)
	UpdateMember(ctx context.Context, member *entities.SpaceMember) error

	CreateExpense(ctx context.Context, expense *entities.SpaceExpense) error
	GetExpenseByID(ctx context.Context, spaceID, expenseID uuidv7.UUID) (*entities.SpaceExpense, error)
	ListExpenses(ctx context.Context, spaceID uuidv7.UUID, limit int, cursorOccurredAt *time.Time, cursorID *uuidv7.UUID) ([]*entities.SpaceExpense, error)
	SoftDeleteExpense(ctx context.Context, spaceID, expenseID uuidv7.UUID) error

	CreateSettlement(ctx context.Context, settlement *entities.Settlement) error
	GetSettlementByID(ctx context.Context, spaceID, settlementID uuidv7.UUID) (*entities.Settlement, error)
	ListSettlements(ctx context.Context, spaceID uuidv7.UUID) ([]*entities.Settlement, error)
	ConfirmSettlement(ctx context.Context, spaceID, settlementID uuidv7.UUID, confirmedAt time.Time) (*entities.Settlement, error)
	CancelSettlement(ctx context.Context, spaceID, settlementID uuidv7.UUID) error

	ComputeMemberBalances(ctx context.Context, spaceID uuidv7.UUID) (map[uuidv7.UUID]int64, error)
}
