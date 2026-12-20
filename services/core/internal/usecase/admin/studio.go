package admin

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const MaxDraftYAMLBytes = entities.MaxDraftYAMLBytes

var (
	ErrDraftTooLarge       = errors.New("template draft exceeds 2 KB limit")
	ErrDraftValidation     = errors.New("template draft failed validation")
	ErrConflict            = errors.New("version conflict")
	ErrSignerUnavailable   = errors.New("bundle signer unavailable")
	ErrInvalidDraftPayload = errors.New("invalid draft payload")
)

// DraftTestReport aliases entities.DraftTestReport.
type DraftTestReport = entities.DraftTestReport

// DraftValidator validates a single template YAML string (RE2 safety, 2KB limit, fixtures, taxonomy).
type DraftValidator interface {
	ValidateDraftYAML(yaml string) entities.DraftTestReport
}

// BundlePublisher signs and stores a new bundle version from validated drafts.
type BundlePublisher interface {
	PublishFromDrafts(ctx context.Context, drafts []entities.TemplateDraft, nextVersion int) (keyID string, sha256Hex string, err error)
}

// StudioService implements Parser Studio operations (templates, bundles, drafts, test, publish).
type StudioService struct {
	repo      portpg.AdminRepository
	validator DraftValidator
	publisher BundlePublisher
	totp      TOTPVerifier
	cipher    SeedCipher
	audit     portpg.AuditLogRepository
	now       func() time.Time
}

func NewStudioService(
	repo portpg.AdminRepository,
	validator DraftValidator,
	publisher BundlePublisher,
	totp TOTPVerifier,
	cipher SeedCipher,
	audit portpg.AuditLogRepository,
	now func() time.Time,
) *StudioService {
	if now == nil {
		now = time.Now
	}
	return &StudioService{
		repo:      repo,
		validator: validator,
		publisher: publisher,
		totp:      totp,
		cipher:    cipher,
		audit:     audit,
		now:       now,
	}
}

func (s *StudioService) ListTemplates(ctx context.Context) ([]entities.AdminTemplateSummary, int, error) {
	since := s.now().UTC().AddDate(0, 0, -7)
	return s.repo.ListTemplateSummaries(ctx, 5, since)
}

func (s *StudioService) ListBundles(ctx context.Context, limit int) ([]entities.AdminBundleSummary, error) {
	return s.repo.ListBundles(ctx, limit)
}

func (s *StudioService) CreateDraft(ctx context.Context, actorID uuidv7.UUID, bankID string, baseTemplateID *string, proposalID *uuidv7.UUID, yaml string) (*entities.TemplateDraft, error) {
	if strings.TrimSpace(bankID) == "" || strings.TrimSpace(yaml) == "" {
		return nil, ErrInvalidDraftPayload
	}
	if len(yaml) > MaxDraftYAMLBytes {
		return nil, ErrDraftTooLarge
	}
	now := s.now().UTC()
	draft := &entities.TemplateDraft{
		ID:             uuidv7.New(),
		BankID:         strings.TrimSpace(bankID),
		BaseTemplateID: baseTemplateID,
		ProposalID:     proposalID,
		YAML:           yaml,
		Version:        1,
		CreatedBy:      &actorID,
		UpdatedBy:      &actorID,
		CreatedAt:      now,
		UpdatedAt:      now,
	}
	if err := s.repo.CreateDraft(ctx, draft); err != nil {
		return nil, err
	}
	if proposalID != nil {
		_ = s.repo.UpdateProposalStatus(ctx, *proposalID, "drafted", nil)
	}
	return draft, nil
}

func (s *StudioService) GetDraft(ctx context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error) {
	return s.repo.GetDraft(ctx, id)
}

func (s *StudioService) ListDrafts(ctx context.Context, limit int) ([]entities.TemplateDraft, error) {
	return s.repo.ListDrafts(ctx, limit)
}

func (s *StudioService) UpdateDraft(ctx context.Context, actorID, id uuidv7.UUID, expectedVersion int, yaml string) (*entities.TemplateDraft, error) {
	if strings.TrimSpace(yaml) == "" || expectedVersion <= 0 {
		return nil, ErrInvalidDraftPayload
	}
	if len(yaml) > MaxDraftYAMLBytes {
		return nil, ErrDraftTooLarge
	}
	updated, err := s.repo.UpdateDraft(ctx, id, expectedVersion, yaml, nil, actorID, s.now().UTC())
	if errors.Is(err, portpg.ErrConflict) {
		return nil, ErrConflict
	}
	return updated, err
}

func (s *StudioService) DeleteDraft(ctx context.Context, id uuidv7.UUID) error {
	return s.repo.DeleteDraft(ctx, id)
}

func (s *StudioService) GetProposal(ctx context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error) {
	return s.repo.GetProposal(ctx, id)
}

func (s *StudioService) TestDraft(ctx context.Context, actorID, id uuidv7.UUID) (*DraftTestReport, error) {
	draft, err := s.repo.GetDraft(ctx, id)
	if err != nil {
		return nil, err
	}
	if len(draft.YAML) > MaxDraftYAMLBytes {
		return &DraftTestReport{Valid: false, Errors: []string{ErrDraftTooLarge.Error()}}, nil
	}
	var report DraftTestReport
	if s.validator != nil {
		report = s.validator.ValidateDraftYAML(draft.YAML)
	} else {
		report = DraftTestReport{Valid: true}
	}
	raw, _ := json.Marshal(report)
	_, _ = s.repo.UpdateDraft(ctx, id, draft.Version, draft.YAML, raw, actorID, s.now().UTC())
	return &report, nil
}

// PublishBundleResult summarizes a newly published bundle version.
type PublishBundleResult struct {
	Version int    `json:"version"`
	KeyID   string `json:"key_id"`
	SHA256  string `json:"sha256"`
}

func (s *StudioService) PublishBundle(ctx context.Context, actorID uuidv7.UUID, totpCode string, draftIDs []uuidv7.UUID, expectedActiveVersion int) (*PublishBundleResult, error) {
	if s.publisher == nil {
		return nil, ErrSignerUnavailable
	}
	cred, err := s.repo.GetCredentialByUserID(ctx, actorID)
	if err != nil {
		return nil, ErrUnauthorized
	}
	if !cred.HasPermission("catalog_publisher") {
		return nil, ErrForbidden
	}
	now := s.now().UTC()
	seed, err := s.cipher.Decrypt(cred.TOTPSeedEnc)
	if err != nil {
		return nil, ErrUnauthorized
	}
	step, err := s.totp.Verify(seed, totpCode, cred.TOTPLastStep, now)
	if err != nil {
		return nil, ErrUnauthorized
	}
	_ = s.repo.RecordLoginSuccess(ctx, actorID, step, now)

	activeVer, err := s.repo.GetActiveBundleVersion(ctx)
	if err != nil {
		return nil, err
	}
	if expectedActiveVersion != activeVer {
		return nil, ErrConflict
	}

	drafts := make([]entities.TemplateDraft, 0, len(draftIDs))
	for _, did := range draftIDs {
		d, err := s.repo.GetDraft(ctx, did)
		if err != nil {
			return nil, err
		}
		if s.validator != nil {
			rep := s.validator.ValidateDraftYAML(d.YAML)
			if !rep.Valid {
				return nil, fmt.Errorf("%w: draft %s (%s)", ErrDraftValidation, d.ID.String(), strings.Join(rep.Errors, "; "))
			}
		}
		drafts = append(drafts, *d)
	}

	nextVersion := activeVer + 1
	keyID, shaHex, err := s.publisher.PublishFromDrafts(ctx, drafts, nextVersion)
	if err != nil {
		return nil, err
	}
	for _, d := range drafts {
		_ = s.repo.MarkDraftPublished(ctx, d.ID, nextVersion, now)
	}
	if s.audit != nil {
		_ = s.audit.Append(ctx, &entities.AuditEntry{
			OccurredAt: now,
			ActorType:  enums.ActorTypeAdmin,
			ActorID:    &actorID,
			Action:     "catalog.publish",
			Meta:       []byte(fmt.Sprintf(`{"version":%d,"key_id":%q}`, nextVersion, keyID)),
		})
	}
	return &PublishBundleResult{
		Version: nextVersion,
		KeyID:   keyID,
		SHA256:  shaHex,
	}, nil
}
