package admin

import (
	"context"
	"errors"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type ucMemRepo struct {
	mu          sync.Mutex
	creds       map[uuidv7.UUID]*entities.AdminCredential
	drafts      map[uuidv7.UUID]*entities.TemplateDraft
	proposals   map[uuidv7.UUID]*entities.TemplateProposal
	activeVer   int
	summaries   []entities.AdminTemplateSummary
	bundles     []entities.AdminBundleSummary
	audits      []entities.AuditEntry
	processedEv map[string]struct{}
}

func newUCMemRepo() *ucMemRepo {
	return &ucMemRepo{
		creds:       make(map[uuidv7.UUID]*entities.AdminCredential),
		drafts:      make(map[uuidv7.UUID]*entities.TemplateDraft),
		proposals:   make(map[uuidv7.UUID]*entities.TemplateProposal),
		activeVer:   2,
		processedEv: make(map[string]struct{}),
	}
}

func (m *ucMemRepo) GetCredentialByEmail(_ context.Context, email string) (*entities.AdminCredential, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, c := range m.creds {
		if strings.EqualFold(c.Email, strings.TrimSpace(email)) {
			cp := *c
			return &cp, nil
		}
	}
	return nil, portpg.ErrNotFound
}

func (m *ucMemRepo) GetCredentialByUserID(_ context.Context, userID uuidv7.UUID) (*entities.AdminCredential, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	c, ok := m.creds[userID]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *c
	return &cp, nil
}

func (m *ucMemRepo) UpsertCredential(_ context.Context, userID uuidv7.UUID, email, passwordHash string, totpSeedEnc []byte, permissions []string, mustChange bool) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.creds[userID] = &entities.AdminCredential{
		UserID:             userID,
		Email:              strings.ToLower(strings.TrimSpace(email)),
		PasswordHash:       passwordHash,
		MustChangePassword: mustChange,
		TOTPSeedEnc:        append([]byte(nil), totpSeedEnc...),
		Permissions:        append([]string(nil), permissions...),
	}
	return nil
}

func (m *ucMemRepo) DeleteCredentialByEmail(_ context.Context, email string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, c := range m.creds {
		if strings.EqualFold(c.Email, strings.TrimSpace(email)) {
			delete(m.creds, id)
			return nil
		}
	}
	return portpg.ErrNotFound
}

func (m *ucMemRepo) RecordLoginFailure(_ context.Context, userID uuidv7.UUID, lockAfter int, lockDuration time.Duration, now time.Time) (int, *time.Time, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	c, ok := m.creds[userID]
	if !ok {
		return 0, nil, portpg.ErrNotFound
	}
	c.FailedCount++
	if lockAfter > 0 && c.FailedCount >= lockAfter {
		lu := now.Add(lockDuration)
		c.LockedUntil = &lu
	}
	return c.FailedCount, c.LockedUntil, nil
}

func (m *ucMemRepo) RecordLoginSuccess(_ context.Context, userID uuidv7.UUID, totpStep int64, _ time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if c, ok := m.creds[userID]; ok {
		c.FailedCount = 0
		c.LockedUntil = nil
		c.TOTPLastStep = totpStep
	}
	return nil
}

func (m *ucMemRepo) UpdatePassword(_ context.Context, userID uuidv7.UUID, passwordHash string, _ time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	c, ok := m.creds[userID]
	if !ok {
		return portpg.ErrNotFound
	}
	c.PasswordHash = passwordHash
	c.MustChangePassword = false
	return nil
}

func (m *ucMemRepo) ListTemplateSummaries(_ context.Context, _ int, _ time.Time) ([]entities.AdminTemplateSummary, int, error) {
	return m.summaries, m.activeVer, nil
}
func (m *ucMemRepo) ListBundles(_ context.Context, _ int) ([]entities.AdminBundleSummary, error) {
	return m.bundles, nil
}
func (m *ucMemRepo) GetActiveBundleVersion(_ context.Context) (int, error) { return m.activeVer, nil }
func (m *ucMemRepo) CreateDraft(_ context.Context, d *entities.TemplateDraft) error {
	cp := *d
	m.drafts[d.ID] = &cp
	return nil
}
func (m *ucMemRepo) GetDraft(_ context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error) {
	d, ok := m.drafts[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *d
	return &cp, nil
}
func (m *ucMemRepo) ListDrafts(_ context.Context, _ int) ([]entities.TemplateDraft, error) {
	var out []entities.TemplateDraft
	for _, d := range m.drafts {
		out = append(out, *d)
	}
	return out, nil
}
func (m *ucMemRepo) UpdateDraft(_ context.Context, id uuidv7.UUID, expectedVersion int, yaml string, lastTest []byte, updatedBy uuidv7.UUID, now time.Time) (*entities.TemplateDraft, error) {
	d, ok := m.drafts[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	if d.Version != expectedVersion {
		return nil, portpg.ErrConflict
	}
	d.YAML = yaml
	d.Version++
	d.UpdatedBy = &updatedBy
	d.UpdatedAt = now
	if lastTest != nil {
		d.LastTestJSON = lastTest
	}
	cp := *d
	return &cp, nil
}
func (m *ucMemRepo) DeleteDraft(_ context.Context, id uuidv7.UUID) error {
	if _, ok := m.drafts[id]; !ok {
		return portpg.ErrNotFound
	}
	delete(m.drafts, id)
	return nil
}
func (m *ucMemRepo) MarkDraftPublished(_ context.Context, id uuidv7.UUID, bundleVersion int, _ time.Time) error {
	if d, ok := m.drafts[id]; ok {
		d.PublishedIn = &bundleVersion
	}
	return nil
}
func (m *ucMemRepo) ListProposals(_ context.Context, _ string, _ int) ([]entities.TemplateProposal, error) {
	var out []entities.TemplateProposal
	for _, p := range m.proposals {
		out = append(out, *p)
	}
	return out, nil
}
func (m *ucMemRepo) GetProposal(_ context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error) {
	p, ok := m.proposals[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *p
	return &cp, nil
}
func (m *ucMemRepo) UpsertProposal(_ context.Context, p *entities.TemplateProposal) error {
	cp := *p
	m.proposals[p.ID] = &cp
	return nil
}
func (m *ucMemRepo) UpdateProposalStatus(_ context.Context, id uuidv7.UUID, status string, rejectReason *string) error {
	p, ok := m.proposals[id]
	if !ok {
		return portpg.ErrNotFound
	}
	p.Status = status
	p.RejectReason = rejectReason
	return nil
}
func (m *ucMemRepo) InsertParseStat(context.Context, *entities.TemplateParseStat) error { return nil }
func (m *ucMemRepo) Append(_ context.Context, entry *entities.AuditEntry) error {
	m.audits = append(m.audits, *entry)
	return nil
}
func (m *ucMemRepo) List(context.Context, int, int) ([]*entities.AuditEntry, error) {
	return nil, nil
}
func (m *ucMemRepo) Exists(_ context.Context, eventID, consumer string) (bool, error) {
	_, ok := m.processedEv[consumer+"|"+eventID]
	return ok, nil
}
func (m *ucMemRepo) Record(_ context.Context, eventID, consumer string) error {
	m.processedEv[consumer+"|"+eventID] = struct{}{}
	return nil
}

type fakeHasher struct{}

func (fakeHasher) Hash(p string) (string, error) { return "h:" + p, nil }
func (fakeHasher) Verify(p, enc string) bool     { return "h:"+p == enc }

type fakeTOTP struct{}

func (fakeTOTP) Verify(_ []byte, code string, last int64, now time.Time) (int64, error) {
	step := now.Unix() / 30
	if code != "123456" || step <= last {
		return 0, errors.New("bad totp")
	}
	return step, nil
}

type fakeCipher struct{}

func (fakeCipher) Encrypt(b []byte) ([]byte, error) { return b, nil }
func (fakeCipher) Decrypt(b []byte) ([]byte, error) { return b, nil }

type fakeTokens struct{}

func (fakeTokens) Issue(uid uuidv7.UUID, _ []string, _ bool, _ time.Duration) (string, string, error) {
	return "tok-" + uid.String(), "jti-1", nil
}

type fakeValidator struct{ valid bool }

func (v fakeValidator) ValidateDraftYAML(string) entities.DraftTestReport {
	return entities.DraftTestReport{Valid: v.valid, FixturesPassed: 1}
}

type fakePublisher struct{}

func (fakePublisher) PublishFromDrafts(context.Context, []entities.TemplateDraft, int) (string, string, error) {
	return "k1", "abc", nil
}

type fakeAI struct{ down bool }

func (a fakeAI) ListClusterSamples(context.Context, string, int) ([]ClusterSample, error) {
	if a.down {
		return nil, ErrAIUnavailable
	}
	return []ClusterSample{{SkeletonText: "خرید {amount}"}}, nil
}
func (a fakeAI) RejectProposal(context.Context, string, string) error {
	if a.down {
		return ErrAIUnavailable
	}
	return nil
}
func (a fakeAI) GetQualityStats(context.Context, int) (*QualityStats, error) {
	if a.down {
		return nil, ErrAIUnavailable
	}
	return &QualityStats{WindowDays: 7, TotalPredictions: 10}, nil
}

func TestAuthStudioProposalUseCases(t *testing.T) {
	now := time.Unix(1_700_000_000, 0).UTC()
	clock := func() time.Time { return now }
	repo := newUCMemRepo()

	auth := NewAuthService(repo, fakeHasher{}, fakeTOTP{}, fakeCipher{}, fakeTokens{}, nil, repo, clock)
	uid := uuidv7.New()
	gr, err := auth.Grant(context.Background(), uid, "op@sf.local", []string{"catalog_publisher"})
	require.NoError(t, err)

	// 5 wrong logins then 6th locks account
	for i := 0; i < 5; i++ {
		_, err := auth.Login(context.Background(), "op@sf.local", "wrong", "123456", "1.2.3.4")
		require.ErrorIs(t, err, ErrUnauthorized)
	}
	_, err = auth.Login(context.Background(), "op@sf.local", "wrong", "123456", "1.2.3.4")
	require.ErrorIs(t, err, ErrAccountLocked)

	// After lockout expires, login succeeds
	now = now.Add(LockoutDuration + time.Minute)
	res, err := auth.Login(context.Background(), "op@sf.local", gr.OneTimePassword, "123456", "1.2.3.4")
	require.NoError(t, err)
	require.True(t, res.MustChangePassword)

	// Refresh + reuse detection + logout
	ref1, err := auth.Refresh(context.Background(), res.RefreshToken)
	require.NoError(t, err)
	_, err = auth.Refresh(context.Background(), res.RefreshToken)
	require.ErrorIs(t, err, ErrUnauthorized)
	require.NoError(t, auth.Logout(context.Background(), ref1.RefreshToken))

	// Change password
	require.ErrorIs(t, auth.ChangePassword(context.Background(), uid, "wrong", "NewStrongPassword!1"), ErrUnauthorized)
	require.NoError(t, auth.ChangePassword(context.Background(), uid, gr.OneTimePassword, "NewStrongPassword!1"))

	// IP rate limit
	for i := 0; i < MaxLoginAttemptsPerHourPerIP; i++ {
		_, _ = auth.Login(context.Background(), "nobody@sf.local", "x", "123456", "9.9.9.9")
	}
	_, err = auth.Login(context.Background(), "nobody@sf.local", "x", "123456", "9.9.9.9")
	require.ErrorIs(t, err, ErrRateLimited)

	// StudioService
	studio := NewStudioService(repo, fakeValidator{valid: true}, fakePublisher{}, fakeTOTP{}, fakeCipher{}, repo, clock)
	_, ver, err := studio.ListTemplates(context.Background())
	require.NoError(t, err)
	require.Equal(t, 2, ver)

	draft, err := studio.CreateDraft(context.Background(), uid, "mellat", nil, nil, "id: d1\npattern: ^x$")
	require.NoError(t, err)
	_, err = studio.UpdateDraft(context.Background(), uid, draft.ID, 99, "id: d1")
	require.ErrorIs(t, err, ErrConflict)
	updated, err := studio.UpdateDraft(context.Background(), uid, draft.ID, 1, "id: d1\npattern: ^y$")
	require.NoError(t, err)
	rep, err := studio.TestDraft(context.Background(), uid, updated.ID)
	require.NoError(t, err)
	require.True(t, rep.Valid)

	now = now.Add(30 * time.Second)
	pub, err := studio.PublishBundle(context.Background(), uid, "123456", []uuidv7.UUID{updated.ID}, 2)
	require.NoError(t, err)
	require.Equal(t, 3, pub.Version)
	require.NoError(t, studio.DeleteDraft(context.Background(), updated.ID))

	// ProposalService + HandleTemplateProposed
	ai := &fakeAI{}
	propSvc := NewProposalService(repo, repo, ai, repo, clock)
	evID := uuidv7.New()
	propID := uuidv7.New()
	payload := []byte(`{"proposal_id":"` + propID.String() + `","cluster_id":"c1","bank_id":"mellat","proposed_pattern":"^x$","proposed_yaml":"id: x","cluster_devices":3}`)
	require.NoError(t, propSvc.HandleTemplateProposed(context.Background(), evID, payload))
	require.NoError(t, propSvc.HandleTemplateProposed(context.Background(), evID, payload)) // idempotent

	props, err := propSvc.ListProposals(context.Background(), "open", 10)
	require.NoError(t, err)
	require.Len(t, props, 1)

	samples, err := propSvc.GetSamples(context.Background(), propID)
	require.NoError(t, err)
	require.Len(t, samples, 1)

	q, err := propSvc.GetQuality(context.Background(), 7)
	require.NoError(t, err)
	require.Equal(t, int64(10), q.TotalPredictions)

	require.NoError(t, propSvc.RejectProposal(context.Background(), uid, propID, "duplicate"))

	ai.down = true
	_, err = propSvc.GetQuality(context.Background(), 7)
	require.ErrorIs(t, err, ErrAIUnavailable)

	// Revoke
	require.NoError(t, auth.Revoke(context.Background(), "op@sf.local"))
}
