package postgres

import (
	"context"
	"errors"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

var ErrConflict = errors.New("conflict")

// AdminRepository manages admin credentials, template drafts, proposals, and parse stats.
type AdminRepository interface {
	// Credentials
	GetCredentialByEmail(ctx context.Context, email string) (*entities.AdminCredential, error)
	GetCredentialByUserID(ctx context.Context, userID uuidv7.UUID) (*entities.AdminCredential, error)
	UpsertCredential(ctx context.Context, userID uuidv7.UUID, email, passwordHash string, totpSeedEnc []byte, permissions []string, mustChange bool) error
	DeleteCredentialByEmail(ctx context.Context, email string) error
	RecordLoginFailure(ctx context.Context, userID uuidv7.UUID, lockAfter int, lockDuration time.Duration, now time.Time) (int, *time.Time, error)
	RecordLoginSuccess(ctx context.Context, userID uuidv7.UUID, totpStep int64, now time.Time) error
	UpdatePassword(ctx context.Context, userID uuidv7.UUID, passwordHash string, now time.Time) error

	// Templates & Bundles (joined / aggregated without N+1)
	ListTemplateSummaries(ctx context.Context, kMinDevices int, since time.Time) ([]entities.AdminTemplateSummary, int, error)
	ListBundles(ctx context.Context, limit int) ([]entities.AdminBundleSummary, error)
	GetActiveBundleVersion(ctx context.Context) (int, error)

	// Drafts
	CreateDraft(ctx context.Context, draft *entities.TemplateDraft) error
	GetDraft(ctx context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error)
	ListDrafts(ctx context.Context, limit int) ([]entities.TemplateDraft, error)
	UpdateDraft(ctx context.Context, id uuidv7.UUID, expectedVersion int, yaml string, lastTest []byte, updatedBy uuidv7.UUID, now time.Time) (*entities.TemplateDraft, error)
	DeleteDraft(ctx context.Context, id uuidv7.UUID) error
	MarkDraftPublished(ctx context.Context, id uuidv7.UUID, bundleVersion int, now time.Time) error

	// Proposals
	ListProposals(ctx context.Context, status string, limit int) ([]entities.TemplateProposal, error)
	GetProposal(ctx context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error)
	UpsertProposal(ctx context.Context, p *entities.TemplateProposal) error
	UpdateProposalStatus(ctx context.Context, id uuidv7.UUID, status string, rejectReason *string) error

	// Parse Stats
	InsertParseStat(ctx context.Context, stat *entities.TemplateParseStat) error
}
