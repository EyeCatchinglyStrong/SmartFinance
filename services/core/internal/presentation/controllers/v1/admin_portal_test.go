package v1_test

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"regexp"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	infraadmin "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/admin"
	infracat "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/catalog"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

type memAdminRepo struct {
	mu          sync.Mutex
	creds       map[uuidv7.UUID]*entities.AdminCredential
	drafts      map[uuidv7.UUID]*entities.TemplateDraft
	proposals   map[uuidv7.UUID]*entities.TemplateProposal
	parseStats  map[string]entities.TemplateParseStat
	bundles     []entities.AdminBundleSummary
	summaries   []entities.AdminTemplateSummary
	activeVer   int
	processedEv map[uuidv7.UUID]struct{}
	audits      []entities.AuditEntry
}

func newMemAdminRepo() *memAdminRepo {
	return &memAdminRepo{
		creds:       make(map[uuidv7.UUID]*entities.AdminCredential),
		drafts:      make(map[uuidv7.UUID]*entities.TemplateDraft),
		proposals:   make(map[uuidv7.UUID]*entities.TemplateProposal),
		parseStats:  make(map[string]entities.TemplateParseStat),
		processedEv: make(map[uuidv7.UUID]struct{}),
		activeVer:   3,
		bundles: []entities.AdminBundleSummary{
			{Version: 3, TaxonomyVersion: 1, KeyID: "k1", PublishedAt: time.Now().UTC()},
		},
	}
}

func (m *memAdminRepo) GetCredentialByEmail(_ context.Context, email string) (*entities.AdminCredential, error) {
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

func (m *memAdminRepo) GetCredentialByUserID(_ context.Context, userID uuidv7.UUID) (*entities.AdminCredential, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	c, ok := m.creds[userID]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *c
	return &cp, nil
}

func (m *memAdminRepo) UpsertCredential(_ context.Context, userID uuidv7.UUID, email, passwordHash string, totpSeedEnc []byte, permissions []string, mustChange bool) error {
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

func (m *memAdminRepo) DeleteCredentialByEmail(_ context.Context, email string) error {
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

func (m *memAdminRepo) RecordLoginFailure(_ context.Context, userID uuidv7.UUID, lockAfter int, lockDuration time.Duration, now time.Time) (int, *time.Time, error) {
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

func (m *memAdminRepo) RecordLoginSuccess(_ context.Context, userID uuidv7.UUID, totpStep int64, _ time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if c, ok := m.creds[userID]; ok {
		c.FailedCount = 0
		c.LockedUntil = nil
		c.TOTPLastStep = totpStep
	}
	return nil
}

func (m *memAdminRepo) UpdatePassword(_ context.Context, userID uuidv7.UUID, passwordHash string, _ time.Time) error {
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

func (m *memAdminRepo) ListTemplateSummaries(_ context.Context, _ int, _ time.Time) ([]entities.AdminTemplateSummary, int, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]entities.AdminTemplateSummary(nil), m.summaries...), m.activeVer, nil
}

func (m *memAdminRepo) ListBundles(_ context.Context, _ int) ([]entities.AdminBundleSummary, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]entities.AdminBundleSummary(nil), m.bundles...), nil
}

func (m *memAdminRepo) GetActiveBundleVersion(_ context.Context) (int, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.activeVer, nil
}

func (m *memAdminRepo) CreateDraft(_ context.Context, d *entities.TemplateDraft) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	cp := *d
	m.drafts[d.ID] = &cp
	return nil
}

func (m *memAdminRepo) GetDraft(_ context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	d, ok := m.drafts[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *d
	return &cp, nil
}

func (m *memAdminRepo) ListDrafts(_ context.Context, _ int) ([]entities.TemplateDraft, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	out := make([]entities.TemplateDraft, 0, len(m.drafts))
	for _, d := range m.drafts {
		out = append(out, *d)
	}
	return out, nil
}

func (m *memAdminRepo) UpdateDraft(_ context.Context, id uuidv7.UUID, expectedVersion int, yaml string, lastTest []byte, updatedBy uuidv7.UUID, now time.Time) (*entities.TemplateDraft, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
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

func (m *memAdminRepo) DeleteDraft(_ context.Context, id uuidv7.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if _, ok := m.drafts[id]; !ok {
		return portpg.ErrNotFound
	}
	delete(m.drafts, id)
	return nil
}

func (m *memAdminRepo) MarkDraftPublished(_ context.Context, id uuidv7.UUID, bundleVersion int, _ time.Time) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if d, ok := m.drafts[id]; ok {
		d.PublishedIn = &bundleVersion
	}
	return nil
}

func (m *memAdminRepo) ListProposals(_ context.Context, status string, _ int) ([]entities.TemplateProposal, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var out []entities.TemplateProposal
	for _, p := range m.proposals {
		if status == "" || p.Status == status {
			out = append(out, *p)
		}
	}
	return out, nil
}

func (m *memAdminRepo) GetProposal(_ context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, ok := m.proposals[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *p
	return &cp, nil
}

func (m *memAdminRepo) UpsertProposal(_ context.Context, p *entities.TemplateProposal) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	cp := *p
	m.proposals[p.ID] = &cp
	return nil
}

func (m *memAdminRepo) UpdateProposalStatus(_ context.Context, id uuidv7.UUID, status string, rejectReason *string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, ok := m.proposals[id]
	if !ok {
		return portpg.ErrNotFound
	}
	p.Status = status
	p.RejectReason = rejectReason
	return nil
}

func (m *memAdminRepo) InsertParseStat(_ context.Context, stat *entities.TemplateParseStat) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	k := stat.Day.Format("2006-01-02") + "|" + stat.TemplateID + "|" + string(stat.ContributorHMAC)
	if _, exists := m.parseStats[k]; exists {
		return portpg.ErrConflict
	}
	m.parseStats[k] = *stat
	return nil
}

func (m *memAdminRepo) Append(_ context.Context, entry *entities.AuditEntry) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.audits = append(m.audits, *entry)
	return nil
}

func (m *memAdminRepo) List(_ context.Context, _, _ int) ([]*entities.AuditEntry, error) {
	return nil, nil
}

type tokenAdapter struct {
	codec *infraadmin.HS256TokenCodec
}

func (t tokenAdapter) Issue(userID uuidv7.UUID, permissions []string, mustChange bool, ttl time.Duration) (string, string, error) {
	tok, claims, err := t.codec.Issue(userID, permissions, mustChange, ttl)
	return tok, claims.JTI, err
}

func (t tokenAdapter) VerifyAdminToken(token string) (*middleware.AdminVerifiedClaims, error) {
	c, err := t.codec.Verify(token)
	if err != nil {
		return nil, err
	}
	return &middleware.AdminVerifiedClaims{
		UserID:             c.Sub,
		Aud:                c.Aud,
		Role:               c.Role,
		Permissions:        c.Permissions,
		MustChangePassword: c.MustChangePassword,
	}, nil
}

type seedCipherAdapter struct{ key []byte }

func (s seedCipherAdapter) Encrypt(seed []byte) ([]byte, error) {
	return infraadmin.EncryptTOTPSeed(s.key, seed)
}
func (s seedCipherAdapter) Decrypt(ct []byte) ([]byte, error) {
	return infraadmin.DecryptTOTPSeed(s.key, ct)
}

type stubPublisher struct {
	repo *memAdminRepo
}

func (p stubPublisher) PublishFromDrafts(_ context.Context, _ []entities.TemplateDraft, nextVersion int) (string, string, error) {
	p.repo.mu.Lock()
	defer p.repo.mu.Unlock()
	p.repo.activeVer = nextVersion
	return "key-1", "deadbeef", nil
}

type stubAIAdmin struct {
	down bool
}

func (a stubAIAdmin) ListClusterSamples(_ context.Context, _ string, _ int) ([]admin.ClusterSample, error) {
	if a.down {
		return nil, admin.ErrAIUnavailable
	}
	return []admin.ClusterSample{{SkeletonText: "خرید {amount} ریال", ShapeKey: "k1", SeenCount: 5}}, nil
}

func (a stubAIAdmin) RejectProposal(_ context.Context, _, _ string) error {
	if a.down {
		return admin.ErrAIUnavailable
	}
	return nil
}

func (a stubAIAdmin) GetQualityStats(_ context.Context, windowDays int) (*admin.QualityStats, error) {
	if a.down {
		return nil, admin.ErrAIUnavailable
	}
	return &admin.QualityStats{
		WindowDays:       windowDays,
		TotalPredictions: 100,
		Level1ShareBP:    7000,
		Level2ShareBP:    1500,
		Level3ShareBP:    1000,
		Level4ShareBP:    500,
		CalibratedAccBP:  9100,
		LLMCostCents:     42,
		GeneratedAt:      time.Now().UTC().Format(time.RFC3339),
	}, nil
}

func (a stubAIAdmin) SubmitSkeletons(_ context.Context, _ []byte, _ []catalog.SkeletonItem) error {
	if a.down {
		return catalog.ErrAIUnavailable
	}
	return nil
}

// assertINV9Clean verifies that no admin response leaks per-user PII, card shapes, IBANs, or synthetic user markers.
func assertINV9Clean(t *testing.T, body string) {
	t.Helper()
	forbidden := []*regexp.Regexp{
		regexp.MustCompile(`آرش`),
		regexp.MustCompile(`09[0-9]{9}`),
		regexp.MustCompile(`\b[0-9]{4}-[0-9]{4}-[0-9]{4}-[0-9]{4}\b`),
		regexp.MustCompile(`IR[0-9]{16,24}`),
	}
	for _, re := range forbidden {
		require.False(t, re.MatchString(body), "INV-9 violation matched %s in %s", re.String(), body)
	}
}

func TestAdminPortal_RBACMatrixAndFlows(t *testing.T) {
	now := time.Unix(1_700_000_000, 0).UTC()
	clockFn := func() time.Time { return now }
	repo := newMemAdminRepo()
	bp := 9600
	repo.summaries = []entities.AdminTemplateSummary{
		{TemplateID: "mellat_pos", BankID: "mellat", BundleVersion: 3, FixtureCount: 4, MatchRateBP: &bp},
		{TemplateID: "blu_pos", BankID: "blubank", BundleVersion: 3, FixtureCount: 2, MatchRateBP: nil},
	}
	propID := uuidv7.New()
	_ = repo.UpsertProposal(context.Background(), &entities.TemplateProposal{
		ID: propID, ClusterID: "cl-1", BankID: "mellat", ProposedPattern: `^خرید (?P<amount>[0-9]+)$`, ProposedYAML: "id: x", ClusterDevices: 4, ProvenanceJSON: []byte(`{}`), Status: "open",
	})

	codec := infraadmin.NewHS256TokenCodec([]byte("secret-admin-key"), clockFn)
	tokAdp := tokenAdapter{codec: codec}
	totp := infraadmin.NewRFC6238TOTPVerifier()
	cipher := seedCipherAdapter{key: []byte("0123456789abcdef0123456789abcdef")}
	hasher := infraadmin.NewArgon2idHasher()

	authSvc := admin.NewAuthService(repo, hasher, totp, cipher, tokAdp, nil, repo, clockFn)
	studioSvc := admin.NewStudioService(repo, infracat.NewDraftYAMLValidator(nil), stubPublisher{repo: repo}, totp, cipher, repo, clockFn)
	aiClient := &stubAIAdmin{}
	propSvc := admin.NewProposalService(repo, nil, aiClient, repo, clockFn)
	telSvc := catalog.NewTelemetryService(repo, aiClient, []byte("hmac-key"), clockFn)

	engine := routes.SetupRouter(routes.RouterConfig{
		Env:                  "test",
		AdminTokenVerifier:   tokAdp,
		AdminAuthCtrl:        v1.NewAdminAuthController(authSvc),
		AdminStudioCtrl:      v1.NewAdminStudioController(studioSvc),
		AdminProposalsCtrl:   v1.NewAdminProposalsController(propSvc),
		CatalogTelemetryCtrl: v1.NewCatalogTelemetryController(telSvc),
	})

	// Seed admin user via Grant, then test login & must-change-password gate.
	adminUID := uuidv7.New()
	grantRes, err := authSvc.Grant(context.Background(), adminUID, "admin@smartfinance.local", []string{"catalog_publisher"})
	require.NoError(t, err)

	// Wrong password -> 401
	badLogin := httptest.NewRequest(http.MethodPost, "/admin/v1/auth/login", strings.NewReader(`{"email":"admin@smartfinance.local","password":"wrong","totp_code":"000000"}`))
	badLogin.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	engine.ServeHTTP(w, badLogin)
	require.Equal(t, http.StatusUnauthorized, w.Code)

	// Valid login (must_change_password=true)
	code1 := totp.GenerateCode(grantRes.TOTPSeed, now.Unix()/30)
	loginBody, _ := json.Marshal(map[string]string{
		"email": "admin@smartfinance.local", "password": grantRes.OneTimePassword, "totp_code": code1,
	})
	req := httptest.NewRequest(http.MethodPost, "/admin/v1/auth/login", bytes.NewReader(loginBody))
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var loginResp map[string]any
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &loginResp))
	require.True(t, loginResp["must_change_password"].(bool))
	accessTok := loginResp["access_token"].(string)
	refreshTok := loginResp["refresh_token"].(string)

	// While must_change_password=true, /admin/v1/templates is blocked with 403.
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/templates", nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusForbidden, w.Code)

	// Change password -> 204
	chBody, _ := json.Marshal(map[string]string{
		"current_password": grantRes.OneTimePassword,
		"new_password":     "MyNewVeryStrongPass#2026",
	})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/password", bytes.NewReader(chBody))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)

	// Re-login after password change (advance 30s for new TOTP step)
	now = now.Add(30 * time.Second)
	code2 := totp.GenerateCode(grantRes.TOTPSeed, now.Unix()/30)
	loginBody, _ = json.Marshal(map[string]string{
		"email": "admin@smartfinance.local", "password": "MyNewVeryStrongPass#2026", "totp_code": code2,
	})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/login", bytes.NewReader(loginBody))
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &loginResp))
	accessTok = loginResp["access_token"].(string)
	refreshTok = loginResp["refresh_token"].(string)

	// Refresh rotation & reuse detection
	refBody, _ := json.Marshal(map[string]string{"refresh_token": refreshTok})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/refresh", bytes.NewReader(refBody))
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	// Reusing old refresh token fails with 401
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/refresh", bytes.NewReader(refBody))
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusUnauthorized, w.Code)

	// T011: Route-table RBAC matrix: every protected /admin/v1/* route -> 401 without token.
	protectedRoutes := [][2]string{
		{http.MethodGet, "/admin/v1/templates"},
		{http.MethodGet, "/admin/v1/bundles"},
		{http.MethodGet, "/admin/v1/template-drafts"},
		{http.MethodGet, "/admin/v1/proposals"},
		{http.MethodGet, "/admin/v1/quality"},
	}
	for _, rt := range protectedRoutes {
		rNoAuth := httptest.NewRequest(rt[0], rt[1], nil)
		rw := httptest.NewRecorder()
		engine.ServeHTTP(rw, rNoAuth)
		require.Equal(t, http.StatusUnauthorized, rw.Code, "route %s %s", rt[0], rt[1])

		rAuth := httptest.NewRequest(rt[0], rt[1], nil)
		rAuth.Header.Set("Authorization", "Bearer "+accessTok)
		rw2 := httptest.NewRecorder()
		engine.ServeHTTP(rw2, rAuth)
		require.Equal(t, http.StatusOK, rw2.Code, "route %s %s", rt[0], rt[1])
		assertINV9Clean(t, rw2.Body.String())
	}

	// Draft create -> test -> update -> publish
	draftYAML := "id: mellat_pos_v2\nbank_id: mellat\npattern: '^خرید (?P<amount>[0-9]+)$'\nfixtures:\n  - id: f1\n    input: 'خرید 12000'\n    matched: true\n"
	dReqBody, _ := json.Marshal(map[string]any{"source": "empty", "bank_id": "mellat", "yaml": draftYAML})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/template-drafts", bytes.NewReader(dReqBody))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusCreated, w.Code)
	var createdDraft struct {
		ID string `json:"id"`
	}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &createdDraft))

	// Test draft
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/template-drafts/"+createdDraft.ID+":test", nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var rep struct {
		Passed   bool `json:"passed"`
		Fixtures []struct {
			Passed bool `json:"passed"`
		} `json:"fixtures"`
	}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &rep))
	require.True(t, rep.Passed)
	require.Len(t, rep.Fixtures, 1)
	require.True(t, rep.Fixtures[0].Passed)

	// Publish bundle with step-up TOTP
	now = now.Add(30 * time.Second)
	code3 := totp.GenerateCode(grantRes.TOTPSeed, now.Unix()/30)
	pubBody, _ := json.Marshal(map[string]any{
		"totp":                    code3,
		"draft_ids":               []string{createdDraft.ID},
		"expected_active_version": 3,
	})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/bundles:publish", bytes.NewReader(pubBody))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusCreated, w.Code)

	// AI down -> 503 on /admin/v1/quality and /v1/catalog/skeletons
	aiClient.down = true
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/quality", nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusServiceUnavailable, w.Code)

	// Catalog telemetry: parse-stats 202 then 409 on duplicate
	psBody := `{"day":"2023-11-14","bundle_version":3,"stats":[{"template_id":"mellat_pos","matched":10,"fallback":1}]}`
	req = httptest.NewRequest(http.MethodPost, "/v1/catalog/parse-stats", strings.NewReader(psBody))
	req.Header.Set("X-Device-Id", "dev-1")
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusAccepted, w.Code)

	req = httptest.NewRequest(http.MethodPost, "/v1/catalog/parse-stats", strings.NewReader(psBody))
	req.Header.Set("X-Device-Id", "dev-1")
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusConflict, w.Code)

	// Skeletons PII gate + 503 when AI down
	skBody := `{"items":[{"bank_id":"mellat","skeleton_text":"خرید {amount} ریال","bundle_version":3},{"bank_id":"mellat","skeleton_text":"کارت 6037991122334455","bundle_version":3}]}`
	req = httptest.NewRequest(http.MethodPost, "/v1/catalog/skeletons", strings.NewReader(skBody))
	req.Header.Set("X-Device-Id", "dev-1")
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusServiceUnavailable, w.Code)

	// Get, Update (200 and 409), Delete draft
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/template-drafts/"+createdDraft.ID, nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	updBody, _ := json.Marshal(map[string]any{"version": 2, "yaml": draftYAML})
	req = httptest.NewRequest(http.MethodPut, "/admin/v1/template-drafts/"+createdDraft.ID, bytes.NewReader(updBody))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	badUpdBody, _ := json.Marshal(map[string]any{"version": 1, "yaml": draftYAML})
	req = httptest.NewRequest(http.MethodPut, "/admin/v1/template-drafts/"+createdDraft.ID, bytes.NewReader(badUpdBody))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusConflict, w.Code)

	// Proposal samples + reject
	aiClient.down = false
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/proposals/"+propID.String()+"/samples", nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	req = httptest.NewRequest(http.MethodPost, "/admin/v1/proposals/"+propID.String()+":reject", strings.NewReader(`{"reason":"duplicate"}`))
	req.Header.Set("Authorization", "Bearer "+accessTok)
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)

	// Delete draft
	req = httptest.NewRequest(http.MethodDelete, "/admin/v1/template-drafts/"+createdDraft.ID, nil)
	req.Header.Set("Authorization", "Bearer "+accessTok)
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)

	// Logout
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/logout", strings.NewReader(`{"refresh_token":"any"}`))
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)

	req = httptest.NewRequest(http.MethodPost, "/v1/catalog/skeletons", strings.NewReader(skBody))
	req.Header.Set("X-Device-Id", "dev-1")
	req.Header.Set("Content-Type", "application/json")
	w = httptest.NewRecorder()
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusAccepted, w.Code)
	var skResp map[string]int
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &skResp))
	require.Equal(t, 1, skResp["accepted"])
	require.Equal(t, 1, skResp["dropped"])
}
