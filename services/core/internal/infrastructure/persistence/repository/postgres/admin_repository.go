package postgres

import (
	"context"
	"encoding/json"
	"errors"
	"strings"
	"time"

	"github.com/lib/pq"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type adminCredentialModel struct {
	UserID             string         `gorm:"column:user_id;primaryKey;type:uuid"`
	Email              string         `gorm:"column:email"`
	PasswordHash       string         `gorm:"column:password_hash"`
	MustChangePassword bool           `gorm:"column:must_change_password"`
	TOTPSeedEnc        []byte         `gorm:"column:totp_seed_enc"`
	TOTPLastStep       int64          `gorm:"column:totp_last_step"`
	Permissions        pq.StringArray `gorm:"column:permissions;type:text[]"`
	FailedCount        int            `gorm:"column:failed_count"`
	LockedUntil        *time.Time     `gorm:"column:locked_until"`
	CreatedAt          time.Time      `gorm:"column:created_at"`
	UpdatedAt          time.Time      `gorm:"column:updated_at"`
}

func (adminCredentialModel) TableName() string { return "core.admin_credentials" }

type templateDraftModel struct {
	ID             string    `gorm:"column:id;primaryKey;type:uuid"`
	BankID         string    `gorm:"column:bank_id"`
	BaseTemplateID *string   `gorm:"column:base_template_id"`
	ProposalID     *string   `gorm:"column:proposal_id;type:uuid"`
	YAML           string    `gorm:"column:yaml"`
	Version        int       `gorm:"column:version"`
	LastTest       []byte    `gorm:"column:last_test;type:jsonb"`
	CreatedBy      *string   `gorm:"column:created_by;type:uuid"`
	UpdatedBy      *string   `gorm:"column:updated_by;type:uuid"`
	CreatedAt      time.Time `gorm:"column:created_at"`
	UpdatedAt      time.Time `gorm:"column:updated_at"`
	PublishedIn    *int      `gorm:"column:published_in"`
}

func (templateDraftModel) TableName() string { return "core.template_drafts" }

type templateProposalModel struct {
	ID              string    `gorm:"column:id;primaryKey;type:uuid"`
	ClusterID       string    `gorm:"column:cluster_id"`
	BankID          string    `gorm:"column:bank_id"`
	BaseTemplateID  *string   `gorm:"column:base_template_id"`
	CurrentPattern  *string   `gorm:"column:current_pattern"`
	ProposedPattern string    `gorm:"column:proposed_pattern"`
	ProposedYAML    string    `gorm:"column:proposed_yaml"`
	ClusterDevices  int       `gorm:"column:cluster_devices"`
	Provenance      []byte    `gorm:"column:provenance;type:jsonb"`
	Status          string    `gorm:"column:status"`
	RejectReason    *string   `gorm:"column:reject_reason"`
	CreatedAt       time.Time `gorm:"column:created_at"`
}

func (templateProposalModel) TableName() string { return "core.template_proposals" }

type templateParseStatModel struct {
	Day             time.Time `gorm:"column:day;primaryKey;type:date"`
	BundleVersion   int       `gorm:"column:bundle_version"`
	TemplateID      string    `gorm:"column:template_id;primaryKey"`
	ContributorHMAC []byte    `gorm:"column:contributor_hmac;primaryKey"`
	Matched         int       `gorm:"column:matched"`
	Fallback        int       `gorm:"column:fallback"`
}

func (templateParseStatModel) TableName() string { return "core.template_parse_stats" }

// AdminRepository implements portpg.AdminRepository using GORM.
type AdminRepository struct {
	db *gorm.DB
}

func NewAdminRepository(db *gorm.DB) *AdminRepository {
	return &AdminRepository{db: db}
}

func toAdminCredEntity(m *adminCredentialModel) (*entities.AdminCredential, error) {
	uid, err := uuidv7.Parse(m.UserID)
	if err != nil {
		return nil, err
	}
	return &entities.AdminCredential{
		UserID:             uid,
		Email:              m.Email,
		PasswordHash:       m.PasswordHash,
		MustChangePassword: m.MustChangePassword,
		TOTPSeedEnc:        append([]byte(nil), m.TOTPSeedEnc...),
		TOTPLastStep:       m.TOTPLastStep,
		Permissions:        append([]string(nil), m.Permissions...),
		FailedCount:        m.FailedCount,
		LockedUntil:        m.LockedUntil,
		CreatedAt:          m.CreatedAt,
		UpdatedAt:          m.UpdatedAt,
	}, nil
}

func (r *AdminRepository) GetCredentialByEmail(ctx context.Context, email string) (*entities.AdminCredential, error) {
	var m adminCredentialModel
	err := r.db.WithContext(ctx).
		Where("LOWER(email) = LOWER(?)", strings.TrimSpace(email)).
		First(&m).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, portpg.ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return toAdminCredEntity(&m)
}

func (r *AdminRepository) GetCredentialByUserID(ctx context.Context, userID uuidv7.UUID) (*entities.AdminCredential, error) {
	var m adminCredentialModel
	err := r.db.WithContext(ctx).
		Where("user_id = ?", userID.String()).
		First(&m).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, portpg.ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return toAdminCredEntity(&m)
}

func (r *AdminRepository) UpsertCredential(ctx context.Context, userID uuidv7.UUID, email, passwordHash string, totpSeedEnc []byte, permissions []string, mustChange bool) error {
	now := time.Now().UTC()
	m := adminCredentialModel{
		UserID:             userID.String(),
		Email:              strings.ToLower(strings.TrimSpace(email)),
		PasswordHash:       passwordHash,
		MustChangePassword: mustChange,
		TOTPSeedEnc:        totpSeedEnc,
		Permissions:        pq.StringArray(permissions),
		CreatedAt:          now,
		UpdatedAt:          now,
	}
	return r.db.WithContext(ctx).
		Clauses(clause.OnConflict{
			Columns: []clause.Column{{Name: "user_id"}},
			DoUpdates: clause.Assignments(map[string]any{
				"email":                m.Email,
				"password_hash":        m.PasswordHash,
				"must_change_password": m.MustChangePassword,
				"totp_seed_enc":        m.TOTPSeedEnc,
				"permissions":          m.Permissions,
				"failed_count":         0,
				"locked_until":         nil,
				"updated_at":           now,
			}),
		}).Create(&m).Error
}

func (r *AdminRepository) DeleteCredentialByEmail(ctx context.Context, email string) error {
	res := r.db.WithContext(ctx).
		Where("LOWER(email) = LOWER(?)", strings.TrimSpace(email)).
		Delete(&adminCredentialModel{})
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return portpg.ErrNotFound
	}
	return nil
}

func (r *AdminRepository) RecordLoginFailure(ctx context.Context, userID uuidv7.UUID, lockAfter int, lockDuration time.Duration, now time.Time) (int, *time.Time, error) {
	var failed int
	var lockedUntil *time.Time
	err := r.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		var m adminCredentialModel
		if err := tx.Clauses(clause.Locking{Strength: "UPDATE"}).
			Where("user_id = ?", userID.String()).First(&m).Error; err != nil {
			return err
		}
		failed = m.FailedCount + 1
		if lockAfter > 0 && failed >= lockAfter {
			lu := now.UTC().Add(lockDuration)
			lockedUntil = &lu
		}
		return tx.Model(&adminCredentialModel{}).
			Where("user_id = ?", userID.String()).
			Updates(map[string]any{
				"failed_count": failed,
				"locked_until": lockedUntil,
				"updated_at":   now.UTC(),
			}).Error
	})
	return failed, lockedUntil, err
}

func (r *AdminRepository) RecordLoginSuccess(ctx context.Context, userID uuidv7.UUID, totpStep int64, now time.Time) error {
	return r.db.WithContext(ctx).Model(&adminCredentialModel{}).
		Where("user_id = ?", userID.String()).
		Updates(map[string]any{
			"failed_count":   0,
			"locked_until":   nil,
			"totp_last_step": totpStep,
			"updated_at":     now.UTC(),
		}).Error
}

func (r *AdminRepository) UpdatePassword(ctx context.Context, userID uuidv7.UUID, passwordHash string, now time.Time) error {
	res := r.db.WithContext(ctx).Model(&adminCredentialModel{}).
		Where("user_id = ?", userID.String()).
		Updates(map[string]any{
			"password_hash":        passwordHash,
			"must_change_password": false,
			"updated_at":           now.UTC(),
		})
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return portpg.ErrNotFound
	}
	return nil
}

func (r *AdminRepository) GetActiveBundleVersion(ctx context.Context) (int, error) {
	var ver int
	err := r.db.WithContext(ctx).
		Raw("SELECT COALESCE(MAX(version), 0) FROM core.template_bundles").
		Scan(&ver).Error
	return ver, err
}

func (r *AdminRepository) ListBundles(ctx context.Context, limit int) ([]entities.AdminBundleSummary, error) {
	if limit <= 0 || limit > 100 {
		limit = 20
	}
	type row struct {
		Version         int       `gorm:"column:version"`
		TaxonomyVersion int       `gorm:"column:taxonomy_version"`
		KeyID           string    `gorm:"column:key_id"`
		PublishedAt     time.Time `gorm:"column:published_at"`
	}
	var rows []row
	err := r.db.WithContext(ctx).Raw(`
		SELECT version, taxonomy_version, COALESCE(key_id, '') AS key_id, published_at
		FROM core.template_bundles
		ORDER BY version DESC
		LIMIT ?
	`, limit).Scan(&rows).Error
	if err != nil {
		return nil, err
	}
	out := make([]entities.AdminBundleSummary, 0, len(rows))
	for _, rw := range rows {
		out = append(out, entities.AdminBundleSummary{
			Version:         rw.Version,
			TaxonomyVersion: rw.TaxonomyVersion,
			KeyID:           rw.KeyID,
			PublishedAt:     rw.PublishedAt,
		})
	}
	return out, nil
}

func (r *AdminRepository) ListTemplateSummaries(ctx context.Context, kMinDevices int, since time.Time) ([]entities.AdminTemplateSummary, int, error) {
	if kMinDevices <= 0 {
		kMinDevices = 5
	}
	type bundleRow struct {
		Version   int    `gorm:"column:version"`
		Canonical []byte `gorm:"column:canonical"`
	}
	var b bundleRow
	err := r.db.WithContext(ctx).Raw(`
		SELECT version, canonical
		FROM core.template_bundles
		ORDER BY version DESC
		LIMIT 1
	`).Scan(&b).Error
	if err != nil {
		return nil, 0, err
	}
	if b.Version == 0 {
		return nil, 0, nil
	}

	type bundleDoc struct {
		Templates []struct {
			ID       string            `json:"id"`
			BankID   string            `json:"bank_id"`
			Fixtures []json.RawMessage `json:"fixtures"`
		} `json:"templates"`
	}
	var doc bundleDoc
	if len(b.Canonical) > 0 {
		_ = json.Unmarshal(b.Canonical, &doc)
	}

	// Single aggregated query for 7-day parse stats and open proposals (zero N+1).
	type statAgg struct {
		TemplateID string `gorm:"column:template_id"`
		Devices    int    `gorm:"column:devices"`
		Matched    int    `gorm:"column:matched"`
		Fallback   int    `gorm:"column:fallback"`
	}
	var statRows []statAgg
	if err := r.db.WithContext(ctx).Raw(`
		SELECT template_id,
		       COUNT(DISTINCT contributor_hmac) AS devices,
		       COALESCE(SUM(matched), 0) AS matched,
		       COALESCE(SUM(fallback), 0) AS fallback
		FROM core.template_parse_stats
		WHERE day >= ?
		GROUP BY template_id
	`, since.UTC().Format("2006-01-02")).Scan(&statRows).Error; err != nil {
		return nil, b.Version, err
	}
	statMap := make(map[string]statAgg, len(statRows))
	for _, s := range statRows {
		statMap[s.TemplateID] = s
	}

	type propAgg struct {
		BaseTemplateID string `gorm:"column:base_template_id"`
		Cnt            int    `gorm:"column:cnt"`
	}
	var propRows []propAgg
	if err := r.db.WithContext(ctx).Raw(`
		SELECT base_template_id, COUNT(*) AS cnt
		FROM core.template_proposals
		WHERE status = 'open' AND base_template_id IS NOT NULL
		GROUP BY base_template_id
	`).Scan(&propRows).Error; err != nil {
		return nil, b.Version, err
	}
	propMap := make(map[string]int, len(propRows))
	for _, p := range propRows {
		propMap[p.BaseTemplateID] = p.Cnt
	}

	out := make([]entities.AdminTemplateSummary, 0, len(doc.Templates))
	for _, tpl := range doc.Templates {
		summary := entities.AdminTemplateSummary{
			TemplateID:    tpl.ID,
			BankID:        tpl.BankID,
			BundleVersion: b.Version,
			FixtureCount:  len(tpl.Fixtures),
			OpenProposals: propMap[tpl.ID],
		}
		if st, ok := statMap[tpl.ID]; ok && st.Devices >= kMinDevices {
			total := st.Matched + st.Fallback
			if total > 0 {
				bp := (st.Matched * 10000) / total
				summary.MatchRateBP = &bp
				summary.NeedsReview = bp < 9500
			}
		}
		out = append(out, summary)
	}
	return out, b.Version, nil
}

func toDraftEntity(m *templateDraftModel) (*entities.TemplateDraft, error) {
	id, err := uuidv7.Parse(m.ID)
	if err != nil {
		return nil, err
	}
	var propID *uuidv7.UUID
	if m.ProposalID != nil {
		p, err := uuidv7.Parse(*m.ProposalID)
		if err == nil {
			propID = &p
		}
	}
	var createdBy, updatedBy *uuidv7.UUID
	if m.CreatedBy != nil {
		u, err := uuidv7.Parse(*m.CreatedBy)
		if err == nil {
			createdBy = &u
		}
	}
	if m.UpdatedBy != nil {
		u, err := uuidv7.Parse(*m.UpdatedBy)
		if err == nil {
			updatedBy = &u
		}
	}
	return &entities.TemplateDraft{
		ID:             id,
		BankID:         m.BankID,
		BaseTemplateID: m.BaseTemplateID,
		ProposalID:     propID,
		YAML:           m.YAML,
		Version:        m.Version,
		LastTestJSON:   m.LastTest,
		CreatedBy:      createdBy,
		UpdatedBy:      updatedBy,
		CreatedAt:      m.CreatedAt,
		UpdatedAt:      m.UpdatedAt,
		PublishedIn:    m.PublishedIn,
	}, nil
}

func (r *AdminRepository) CreateDraft(ctx context.Context, draft *entities.TemplateDraft) error {
	var propID, createdBy, updatedBy *string
	if draft.ProposalID != nil {
		s := draft.ProposalID.String()
		propID = &s
	}
	if draft.CreatedBy != nil {
		s := draft.CreatedBy.String()
		createdBy = &s
	}
	if draft.UpdatedBy != nil {
		s := draft.UpdatedBy.String()
		updatedBy = &s
	}
	m := templateDraftModel{
		ID:             draft.ID.String(),
		BankID:         draft.BankID,
		BaseTemplateID: draft.BaseTemplateID,
		ProposalID:     propID,
		YAML:           draft.YAML,
		Version:        draft.Version,
		LastTest:       draft.LastTestJSON,
		CreatedBy:      createdBy,
		UpdatedBy:      updatedBy,
		CreatedAt:      draft.CreatedAt,
		UpdatedAt:      draft.UpdatedAt,
		PublishedIn:    draft.PublishedIn,
	}
	return r.db.WithContext(ctx).Create(&m).Error
}

func (r *AdminRepository) GetDraft(ctx context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error) {
	var m templateDraftModel
	err := r.db.WithContext(ctx).Where("id = ?", id.String()).First(&m).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, portpg.ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return toDraftEntity(&m)
}

func (r *AdminRepository) ListDrafts(ctx context.Context, limit int) ([]entities.TemplateDraft, error) {
	if limit <= 0 || limit > 100 {
		limit = 50
	}
	var rows []templateDraftModel
	if err := r.db.WithContext(ctx).Order("updated_at DESC").Limit(limit).Find(&rows).Error; err != nil {
		return nil, err
	}
	out := make([]entities.TemplateDraft, 0, len(rows))
	for i := range rows {
		d, err := toDraftEntity(&rows[i])
		if err != nil {
			return nil, err
		}
		out = append(out, *d)
	}
	return out, nil
}

func (r *AdminRepository) UpdateDraft(ctx context.Context, id uuidv7.UUID, expectedVersion int, yaml string, lastTest []byte, updatedBy uuidv7.UUID, now time.Time) (*entities.TemplateDraft, error) {
	uidStr := updatedBy.String()
	updates := map[string]any{
		"yaml":       yaml,
		"version":    expectedVersion + 1,
		"updated_by": uidStr,
		"updated_at": now.UTC(),
	}
	if lastTest != nil {
		updates["last_test"] = lastTest
	}
	res := r.db.WithContext(ctx).Model(&templateDraftModel{}).
		Where("id = ? AND version = ?", id.String(), expectedVersion).
		Updates(updates)
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected == 0 {
		_, err := r.GetDraft(ctx, id)
		if errors.Is(err, portpg.ErrNotFound) {
			return nil, portpg.ErrNotFound
		}
		return nil, portpg.ErrConflict
	}
	return r.GetDraft(ctx, id)
}

func (r *AdminRepository) DeleteDraft(ctx context.Context, id uuidv7.UUID) error {
	res := r.db.WithContext(ctx).Where("id = ?", id.String()).Delete(&templateDraftModel{})
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return portpg.ErrNotFound
	}
	return nil
}

func (r *AdminRepository) MarkDraftPublished(ctx context.Context, id uuidv7.UUID, bundleVersion int, now time.Time) error {
	return r.db.WithContext(ctx).Model(&templateDraftModel{}).
		Where("id = ?", id.String()).
		Updates(map[string]any{
			"published_in": bundleVersion,
			"updated_at":   now.UTC(),
		}).Error
}

func toProposalEntity(m *templateProposalModel) (*entities.TemplateProposal, error) {
	id, err := uuidv7.Parse(m.ID)
	if err != nil {
		return nil, err
	}
	return &entities.TemplateProposal{
		ID:              id,
		ClusterID:       m.ClusterID,
		BankID:          m.BankID,
		BaseTemplateID:  m.BaseTemplateID,
		CurrentPattern:  m.CurrentPattern,
		ProposedPattern: m.ProposedPattern,
		ProposedYAML:    m.ProposedYAML,
		ClusterDevices:  m.ClusterDevices,
		ProvenanceJSON:  m.Provenance,
		Status:          m.Status,
		RejectReason:    m.RejectReason,
		CreatedAt:       m.CreatedAt,
	}, nil
}

func (r *AdminRepository) ListProposals(ctx context.Context, status string, limit int) ([]entities.TemplateProposal, error) {
	if limit <= 0 || limit > 100 {
		limit = 50
	}
	q := r.db.WithContext(ctx).Model(&templateProposalModel{})
	if status != "" {
		q = q.Where("status = ?", status)
	}
	var rows []templateProposalModel
	if err := q.Order("created_at DESC").Limit(limit).Find(&rows).Error; err != nil {
		return nil, err
	}
	out := make([]entities.TemplateProposal, 0, len(rows))
	for i := range rows {
		p, err := toProposalEntity(&rows[i])
		if err != nil {
			return nil, err
		}
		out = append(out, *p)
	}
	return out, nil
}

func (r *AdminRepository) GetProposal(ctx context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error) {
	var m templateProposalModel
	err := r.db.WithContext(ctx).Where("id = ?", id.String()).First(&m).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, portpg.ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	return toProposalEntity(&m)
}

func (r *AdminRepository) UpsertProposal(ctx context.Context, p *entities.TemplateProposal) error {
	m := templateProposalModel{
		ID:              p.ID.String(),
		ClusterID:       p.ClusterID,
		BankID:          p.BankID,
		BaseTemplateID:  p.BaseTemplateID,
		CurrentPattern:  p.CurrentPattern,
		ProposedPattern: p.ProposedPattern,
		ProposedYAML:    p.ProposedYAML,
		ClusterDevices:  p.ClusterDevices,
		Provenance:      p.ProvenanceJSON,
		Status:          p.Status,
		RejectReason:    p.RejectReason,
		CreatedAt:       p.CreatedAt,
	}
	return r.db.WithContext(ctx).
		Clauses(clause.OnConflict{DoNothing: true}).
		Create(&m).Error
}

func (r *AdminRepository) UpdateProposalStatus(ctx context.Context, id uuidv7.UUID, status string, rejectReason *string) error {
	res := r.db.WithContext(ctx).Model(&templateProposalModel{}).
		Where("id = ?", id.String()).
		Updates(map[string]any{
			"status":        status,
			"reject_reason": rejectReason,
		})
	if res.Error != nil {
		return res.Error
	}
	if res.RowsAffected == 0 {
		return portpg.ErrNotFound
	}
	return nil
}

func (r *AdminRepository) InsertParseStat(ctx context.Context, stat *entities.TemplateParseStat) error {
	m := templateParseStatModel{
		Day:             stat.Day.UTC().Truncate(24 * time.Hour),
		BundleVersion:   stat.BundleVersion,
		TemplateID:      stat.TemplateID,
		ContributorHMAC: stat.ContributorHMAC,
		Matched:         stat.Matched,
		Fallback:        stat.Fallback,
	}
	err := r.db.WithContext(ctx).Create(&m).Error
	if err != nil && isUniqueViolation(err) {
		return portpg.ErrConflict
	}
	return err
}

func isUniqueViolation(err error) bool {
	if err == nil {
		return false
	}
	msg := err.Error()
	return strings.Contains(msg, "23505") || strings.Contains(strings.ToLower(msg), "duplicate key")
}
