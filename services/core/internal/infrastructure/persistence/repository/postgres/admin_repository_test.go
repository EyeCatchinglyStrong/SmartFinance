package postgres

import (
	"errors"
	"testing"
	"time"

	"github.com/lib/pq"
	"github.com/stretchr/testify/require"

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
