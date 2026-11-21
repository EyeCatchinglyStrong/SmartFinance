package postgres

import (
	"context"
	"crypto/rand"
	"errors"
	"testing"
	"time"

	"github.com/lib/pq"
	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestAdminRepositoryHelpers(t *testing.T) {
	require.Equal(t, "core.admin_credentials", (adminCredentialModel{}).TableName())
	require.Equal(t, "core.template_drafts", (templateDraftModel{}).TableName())
	require.Equal(t, "core.template_proposals", (templateProposalModel{}).TableName())
	require.Equal(t, "core.template_parse_stats", (templateParseStatModel{}).TableName())

	require.True(t, isUniqueViolation(errors.New("ERROR: duplicate key value violates unique constraint (SQLSTATE 23505)")))
	require.False(t, isUniqueViolation(errors.New("connection refused")))
	require.False(t, isUniqueViolation(nil))

	uid := uuidv7.New()
	cred, err := toAdminCredEntity(&adminCredentialModel{
		UserID:       uid.String(),
		Email:        "op@sf.local",
		PasswordHash: "hash",
		Permissions:  pq.StringArray{"catalog_publisher"},
		CreatedAt:    time.Now().UTC(),
	})
	require.NoError(t, err)
	require.Equal(t, uid, cred.UserID)
	require.True(t, cred.HasPermission("catalog_publisher"))

	did := uuidv7.New()
	pid := uuidv7.New()
	pidStr := pid.String()
	uidStr := uid.String()
	draft, err := toDraftEntity(&templateDraftModel{
		ID:         did.String(),
		BankID:     "mellat",
		ProposalID: &pidStr,
		CreatedBy:  &uidStr,
		UpdatedBy:  &uidStr,
		YAML:       "id: t1",
		Version:    2,
	})
	require.NoError(t, err)
	require.Equal(t, did, draft.ID)
	require.Equal(t, pid, *draft.ProposalID)

	prop, err := toProposalEntity(&templateProposalModel{
		ID:              pid.String(),
		ClusterID:       "cl-1",
		BankID:          "mellat",
		ProposedPattern: "^x$",
		ProposedYAML:    "id: x",
		Status:          "open",
	})
	require.NoError(t, err)
	require.Equal(t, pid, prop.ID)
}

func TestAdminRepository_Integration(t *testing.T) {
	db := getTestDB(t)
	ctx := context.Background()
	userRepo := NewUserRepository(db)
	adminRepo := NewAdminRepository(db)

	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)
	adminUser := &entities.User{
		PhoneHMAC:  hmac,
		Role:       enums.UserRoleAdmin,
		DEKWrapped: []byte("dek"),
		KEKID:      "kek-1",
	}
	require.NoError(t, userRepo.Create(ctx, adminUser))
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, adminUser.ID.ToGoogleUUID()).Error
	})

	email := "admin-" + adminUser.ID.String() + "@smartfinance.local"
	require.NoError(t, adminRepo.UpsertCredential(ctx, adminUser.ID, email, "hash1", []byte("seed"), []string{"catalog_publisher"}, true))
	got, err := adminRepo.GetCredentialByEmail(ctx, email)
	require.NoError(t, err)
	require.Equal(t, adminUser.ID, got.UserID)

	got2, err := adminRepo.GetCredentialByUserID(ctx, adminUser.ID)
	require.NoError(t, err)
	require.Equal(t, email, got2.Email)

	_, _, err = adminRepo.RecordLoginFailure(ctx, adminUser.ID, 6, 15*time.Minute, time.Now().UTC())
	require.NoError(t, err)
	require.NoError(t, adminRepo.RecordLoginSuccess(ctx, adminUser.ID, 123, time.Now().UTC()))
	require.NoError(t, adminRepo.UpdatePassword(ctx, adminUser.ID, "hash2", time.Now().UTC()))

	// Drafts CRUD
	draft := &entities.TemplateDraft{
		ID:        uuidv7.New(),
		BankID:    "mellat",
		YAML:      "id: t1\npattern: ^x$",
		Version:   1,
		CreatedBy: &adminUser.ID,
		UpdatedBy: &adminUser.ID,
		CreatedAt: time.Now().UTC(),
		UpdatedAt: time.Now().UTC(),
	}
	require.NoError(t, adminRepo.CreateDraft(ctx, draft))
	gotDraft, err := adminRepo.GetDraft(ctx, draft.ID)
	require.NoError(t, err)
	require.Equal(t, "mellat", gotDraft.BankID)
	listD, err := adminRepo.ListDrafts(ctx, 10)
	require.NoError(t, err)
	require.NotEmpty(t, listD)
	updDraft, err := adminRepo.UpdateDraft(ctx, draft.ID, 1, "id: t1\npattern: ^y$", []byte(`{"valid":true}`), adminUser.ID, time.Now().UTC())
	require.NoError(t, err)
	require.Equal(t, 2, updDraft.Version)
	require.NoError(t, adminRepo.DeleteDraft(ctx, draft.ID))

	// Proposals & ParseStats
	prop := &entities.TemplateProposal{
		ID:              uuidv7.New(),
		ClusterID:       "cl-" + uuidv7.New().String(),
		BankID:          "mellat",
		ProposedPattern: "^x$",
		ProposedYAML:    "id: x",
		ClusterDevices:  3,
		ProvenanceJSON:  []byte(`{}`),
		Status:          "open",
		CreatedAt:       time.Now().UTC(),
	}
	require.NoError(t, adminRepo.UpsertProposal(ctx, prop))
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.template_proposals WHERE id = ?`, prop.ID.ToGoogleUUID()).Error
	})
	gotProp, err := adminRepo.GetProposal(ctx, prop.ID)
	require.NoError(t, err)
	require.Equal(t, prop.ClusterID, gotProp.ClusterID)
	_, err = adminRepo.ListProposals(ctx, "open", 10)
	require.NoError(t, err)
	reason := "dup"
	require.NoError(t, adminRepo.UpdateProposalStatus(ctx, prop.ID, "rejected", &reason))

	_, _, err = adminRepo.ListTemplateSummaries(ctx, 5, time.Now().UTC().AddDate(0, 0, -7))
	require.NoError(t, err)
	_, err = adminRepo.ListBundles(ctx, 10)
	require.NoError(t, err)
	_, err = adminRepo.GetActiveBundleVersion(ctx)
	require.NoError(t, err)

	stat := &entities.TemplateParseStat{
		Day:             time.Now().UTC().Truncate(24 * time.Hour),
		BundleVersion:   1,
		TemplateID:      "t1",
		ContributorHMAC: hmac,
		Matched:         3,
		Fallback:        1,
	}
	require.NoError(t, adminRepo.InsertParseStat(ctx, stat))
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.template_parse_stats WHERE contributor_hmac = ?`, hmac).Error
	})

	require.NoError(t, adminRepo.DeleteCredentialByEmail(ctx, email))
}
