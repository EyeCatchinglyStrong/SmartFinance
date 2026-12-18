package catalog

import (
	"context"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type stubTelRepo struct {
	seen map[string]bool
}

func (s *stubTelRepo) GetCredentialByEmail(context.Context, string) (*entities.AdminCredential, error) {
	return nil, nil
}
func (s *stubTelRepo) GetCredentialByUserID(context.Context, uuidv7.UUID) (*entities.AdminCredential, error) {
	return nil, nil
}
func (s *stubTelRepo) UpsertCredential(context.Context, uuidv7.UUID, string, string, []byte, []string, bool) error {
	return nil
}
func (s *stubTelRepo) DeleteCredentialByEmail(context.Context, string) error { return nil }
func (s *stubTelRepo) RecordLoginFailure(context.Context, uuidv7.UUID, int, time.Duration, time.Time) (int, *time.Time, error) {
	return 0, nil, nil
}
func (s *stubTelRepo) RecordLoginSuccess(context.Context, uuidv7.UUID, int64, time.Time) error {
	return nil
}
func (s *stubTelRepo) UpdatePassword(context.Context, uuidv7.UUID, string, time.Time) error {
	return nil
}
func (s *stubTelRepo) ListTemplateSummaries(context.Context, int, time.Time) ([]entities.AdminTemplateSummary, int, error) {
	return nil, 0, nil
}
func (s *stubTelRepo) ListBundles(context.Context, int) ([]entities.AdminBundleSummary, error) {
	return nil, nil
}
func (s *stubTelRepo) GetActiveBundleVersion(context.Context) (int, error)        { return 0, nil }
func (s *stubTelRepo) CreateDraft(context.Context, *entities.TemplateDraft) error { return nil }
func (s *stubTelRepo) GetDraft(context.Context, uuidv7.UUID) (*entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubTelRepo) ListDrafts(context.Context, int) ([]entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubTelRepo) UpdateDraft(context.Context, uuidv7.UUID, int, string, []byte, uuidv7.UUID, time.Time) (*entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubTelRepo) DeleteDraft(context.Context, uuidv7.UUID) error { return nil }
func (s *stubTelRepo) MarkDraftPublished(context.Context, uuidv7.UUID, int, time.Time) error {
	return nil
}
func (s *stubTelRepo) ListProposals(context.Context, string, int) ([]entities.TemplateProposal, error) {
	return nil, nil
}
func (s *stubTelRepo) GetProposal(context.Context, uuidv7.UUID) (*entities.TemplateProposal, error) {
	return nil, nil
}
func (s *stubTelRepo) UpsertProposal(context.Context, *entities.TemplateProposal) error { return nil }
func (s *stubTelRepo) UpdateProposalStatus(context.Context, uuidv7.UUID, string, *string) error {
	return nil
}
func (s *stubTelRepo) InsertParseStat(_ context.Context, st *entities.TemplateParseStat) error {
	k := st.Day.Format("2006-01-02") + "|" + st.TemplateID
	if s.seen[k] {
		return portpg.ErrConflict
	}
	s.seen[k] = true
	return nil
}

type stubAIForwarder struct {
	down  bool
	count int
}

func (f *stubAIForwarder) SubmitSkeletons(_ context.Context, _ []byte, items []SkeletonItem) error {
	if f.down {
		return ErrAIUnavailable
	}
	f.count += len(items)
	return nil
}

func TestScrubSkeletonAndTelemetryService(t *testing.T) {
	require.True(t, ScrubSkeleton("خرید {amount} ریال از {merchant}"))
	require.False(t, ScrubSkeleton("کارت 6037991122334455"))
	require.False(t, ScrubSkeleton("IR123456789012345678901234"))
	require.False(t, ScrubSkeleton("خرید {secret_phone}"))

	now := time.Date(2026, 11, 21, 10, 0, 0, 0, time.UTC)
	repo := &stubTelRepo{seen: make(map[string]bool)}
	ai := &stubAIForwarder{}
	svc := NewTelemetryService(repo, ai, []byte("hmac-key"), func() time.Time { return now })

	// 21 items rejected with ErrValidation
	tooMany := make([]SkeletonItem, 21)
	_, _, err := svc.SubmitSkeletons(context.Background(), "dev-1", tooMany)
	require.ErrorIs(t, err, ErrValidation)

	// 20 items succeed (15 clean, 5 dropped)
	batch := make([]SkeletonItem, 20)
	for i := range batch {
		if i < 15 {
			batch[i] = SkeletonItem{BankID: "mellat", SkeletonText: "خرید {amount}"}
		} else {
			batch[i] = SkeletonItem{BankID: "mellat", SkeletonText: "کارت 60379911"}
		}
	}
	acc, drp, err := svc.SubmitSkeletons(context.Background(), "dev-1", batch)
	require.NoError(t, err)
	require.Equal(t, 15, acc)
	require.Equal(t, 5, drp)

	// 21st item on same day hits ErrRateLimited
	_, _, err = svc.SubmitSkeletons(context.Background(), "dev-1", []SkeletonItem{{BankID: "mellat", SkeletonText: "خرید {amount}"}})
	require.ErrorIs(t, err, ErrRateLimited)

	// AI down -> ErrAIUnavailable
	ai.down = true
	_, _, err = svc.SubmitSkeletons(context.Background(), "dev-2", []SkeletonItem{{BankID: "mellat", SkeletonText: "خرید {amount}"}})
	require.ErrorIs(t, err, ErrAIUnavailable)

	// ParseStats: future day fails, today succeeds, duplicate -> ErrConflict
	err = svc.SubmitParseStats(context.Background(), "dev-1", now.Add(48*time.Hour), 1, []ParseStatItem{{TemplateID: "t1", Matched: 1}})
	require.ErrorIs(t, err, ErrValidation)

	err = svc.SubmitParseStats(context.Background(), "dev-1", now, 1, []ParseStatItem{{TemplateID: "t1", Matched: 5, Fallback: 1}})
	require.NoError(t, err)

	err = svc.SubmitParseStats(context.Background(), "dev-1", now, 1, []ParseStatItem{{TemplateID: "t1", Matched: 5, Fallback: 1}})
	require.ErrorIs(t, err, ErrConflict)
}

type stubQuotaStore struct {
	used map[string]int
}

func (q *stubQuotaStore) Reserve(_ context.Context, deviceID, day string, count, limit int) (bool, error) {
	k := deviceID + "|" + day
	if q.used[k]+count > limit {
		return false, nil
	}
	q.used[k] += count
	return true, nil
}

func (q *stubQuotaStore) Release(_ context.Context, deviceID, day string, count int) error {
	k := deviceID + "|" + day
	q.used[k] -= count
	if q.used[k] < 0 {
		q.used[k] = 0
	}
	return nil
}

func TestTelemetryService_ExternalQuotaStore(t *testing.T) {
	now := time.Date(2026, 12, 16, 10, 0, 0, 0, time.UTC)
	repo := &stubTelRepo{seen: make(map[string]bool)}
	ai := &stubAIForwarder{}
	qs := &stubQuotaStore{used: make(map[string]int)}
	svc := NewTelemetryService(repo, ai, []byte("hmac-key"), func() time.Time { return now }).WithQuotaStore(qs)

	// AI down releases the reserved quota.
	ai.down = true
	_, _, err := svc.SubmitSkeletons(context.Background(), "dev-1", []SkeletonItem{{BankID: "mellat", SenderID: "9830001", SkeletonText: "خرید {amount}"}})
	require.ErrorIs(t, err, ErrAIUnavailable)
	require.Equal(t, 0, qs.used["dev-1|2026-12-16"])

	// AI up reserves quota and enforces 20/day limit.
	ai.down = false
	batch := make([]SkeletonItem, 20)
	for i := range batch {
		batch[i] = SkeletonItem{BankID: "mellat", SenderID: "9830001", SkeletonText: "خرید {amount}"}
	}
	acc, drp, err := svc.SubmitSkeletons(context.Background(), "dev-1", batch)
	require.NoError(t, err)
	require.Equal(t, 20, acc)
	require.Equal(t, 0, drp)
	require.Equal(t, 20, qs.used["dev-1|2026-12-16"])

	_, _, err = svc.SubmitSkeletons(context.Background(), "dev-1", []SkeletonItem{{BankID: "mellat", SkeletonText: "خرید {amount}"}})
	require.ErrorIs(t, err, ErrRateLimited)
}

func TestSubmitSkeletons_DropsPersonalPhoneSenders(t *testing.T) {
	require.True(t, IsPersonalPhoneSender("+989123456789"))
	require.True(t, IsPersonalPhoneSender("09123456789"))
	require.True(t, IsPersonalPhoneSender("۰۹۱۲۳۴۵۶۷۸۹"))
	require.False(t, IsPersonalPhoneSender("9830001"))
	require.False(t, IsPersonalPhoneSender("BankMelli"))

	now := time.Date(2026, 12, 16, 10, 0, 0, 0, time.UTC)
	repo := &stubTelRepo{seen: make(map[string]bool)}
	ai := &stubAIForwarder{}
	svc := NewTelemetryService(repo, ai, []byte("hmac-key"), func() time.Time { return now })

	acc, drp, err := svc.SubmitSkeletons(context.Background(), "dev-p", []SkeletonItem{
		{BankID: "unknown", SenderID: "+989123456789", SkeletonText: "واریز {amount} ریال"},
		{BankID: "mellat", SenderID: "9830001", SkeletonText: "خرید {amount} ریال"},
	})
	require.NoError(t, err)
	require.Equal(t, 1, acc)
	require.Equal(t, 1, drp)
	require.Equal(t, 1, ai.count)
}
