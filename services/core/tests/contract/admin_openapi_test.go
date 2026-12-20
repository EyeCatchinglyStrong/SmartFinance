package contract

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

type contractAdminTokenVerifier struct{}

func (contractAdminTokenVerifier) VerifyAdminToken(tok string) (*middleware.AdminVerifiedClaims, error) {
	switch tok {
	case "publisher-tok":
		return &middleware.AdminVerifiedClaims{
			UserID:      "0193a1b2-0000-7000-8000-000000000001",
			Aud:         "admin",
			Role:        "admin",
			Permissions: []string{"catalog_publisher"},
		}, nil
	case "viewer-tok":
		return &middleware.AdminVerifiedClaims{
			UserID:      "0193a1b2-0000-7000-8000-000000000002",
			Aud:         "admin",
			Role:        "admin",
			Permissions: []string{"viewer"},
		}, nil
	default:
		return nil, errors.New("invalid admin token")
	}
}

type contractAdminRepo struct {
	mu        sync.Mutex
	creds     map[uuidv7.UUID]*entities.AdminCredential
	drafts    map[uuidv7.UUID]*entities.TemplateDraft
	proposals map[uuidv7.UUID]*entities.TemplateProposal
	bundles   []entities.AdminBundleSummary
	summaries []entities.AdminTemplateSummary
	activeVer int
}

func (r *contractAdminRepo) GetCredentialByEmail(_ context.Context, _ string) (*entities.AdminCredential, error) {
	return nil, portpg.ErrNotFound
}
func (r *contractAdminRepo) GetCredentialByUserID(_ context.Context, id uuidv7.UUID) (*entities.AdminCredential, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	c, ok := r.creds[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *c
	return &cp, nil
}
func (r *contractAdminRepo) UpsertCredential(context.Context, uuidv7.UUID, string, string, []byte, []string, bool) error {
	return nil
}
func (r *contractAdminRepo) DeleteCredentialByEmail(context.Context, string) error { return nil }
func (r *contractAdminRepo) RecordLoginFailure(context.Context, uuidv7.UUID, int, time.Duration, time.Time) (int, *time.Time, error) {
	return 0, nil, nil
}
func (r *contractAdminRepo) RecordLoginSuccess(context.Context, uuidv7.UUID, int64, time.Time) error {
	return nil
}
func (r *contractAdminRepo) UpdatePassword(context.Context, uuidv7.UUID, string, time.Time) error {
	return nil
}
func (r *contractAdminRepo) ListTemplateSummaries(context.Context, int, time.Time) ([]entities.AdminTemplateSummary, int, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	return append([]entities.AdminTemplateSummary(nil), r.summaries...), r.activeVer, nil
}
func (r *contractAdminRepo) ListBundles(context.Context, int) ([]entities.AdminBundleSummary, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	return append([]entities.AdminBundleSummary(nil), r.bundles...), nil
}
func (r *contractAdminRepo) GetActiveBundleVersion(context.Context) (int, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	return r.activeVer, nil
}
func (r *contractAdminRepo) CreateDraft(_ context.Context, d *entities.TemplateDraft) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	cp := *d
	r.drafts[d.ID] = &cp
	return nil
}
func (r *contractAdminRepo) GetDraft(_ context.Context, id uuidv7.UUID) (*entities.TemplateDraft, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	d, ok := r.drafts[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *d
	return &cp, nil
}
func (r *contractAdminRepo) ListDrafts(context.Context, int) ([]entities.TemplateDraft, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	out := make([]entities.TemplateDraft, 0, len(r.drafts))
	for _, d := range r.drafts {
		out = append(out, *d)
	}
	return out, nil
}
func (r *contractAdminRepo) UpdateDraft(_ context.Context, id uuidv7.UUID, expectedVersion int, yaml string, lastTest []byte, updatedBy uuidv7.UUID, now time.Time) (*entities.TemplateDraft, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	d, ok := r.drafts[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	if d.Version != expectedVersion {
		return nil, portpg.ErrConflict
	}
	d.Version++
	d.YAML = yaml
	d.UpdatedBy = &updatedBy
	d.UpdatedAt = now
	if lastTest != nil {
		d.LastTestJSON = lastTest
	}
	cp := *d
	return &cp, nil
}
func (r *contractAdminRepo) DeleteDraft(_ context.Context, id uuidv7.UUID) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	if _, ok := r.drafts[id]; !ok {
		return portpg.ErrNotFound
	}
	delete(r.drafts, id)
	return nil
}
func (r *contractAdminRepo) MarkDraftPublished(context.Context, uuidv7.UUID, int, time.Time) error {
	return nil
}
func (r *contractAdminRepo) ListProposals(_ context.Context, status string, _ int) ([]entities.TemplateProposal, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	out := make([]entities.TemplateProposal, 0, len(r.proposals))
	for _, p := range r.proposals {
		if status == "" || p.Status == status {
			out = append(out, *p)
		}
	}
	return out, nil
}
func (r *contractAdminRepo) GetProposal(_ context.Context, id uuidv7.UUID) (*entities.TemplateProposal, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	p, ok := r.proposals[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *p
	return &cp, nil
}
func (r *contractAdminRepo) InsertProposalIfAbsent(context.Context, *entities.TemplateProposal) (bool, error) {
	return true, nil
}
func (r *contractAdminRepo) UpsertProposal(context.Context, *entities.TemplateProposal) error {
	return nil
}
func (r *contractAdminRepo) UpdateProposalStatus(_ context.Context, id uuidv7.UUID, status string, reason *string) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	p, ok := r.proposals[id]
	if !ok {
		return portpg.ErrNotFound
	}
	p.Status = status
	p.RejectReason = reason
	return nil
}
func (r *contractAdminRepo) UpsertParseStats(context.Context, []entities.TemplateParseStat) error {
	return nil
}
func (r *contractAdminRepo) InsertParseStat(context.Context, *entities.TemplateParseStat) error {
	return nil
}

type contractSeedCipher struct{}

func (contractSeedCipher) Encrypt(b []byte) ([]byte, error) { return b, nil }
func (contractSeedCipher) Decrypt(b []byte) ([]byte, error) { return b, nil }

type contractTOTP struct{}

func (contractTOTP) Verify(_ []byte, code string, _ int64, _ time.Time) (int64, error) {
	if code == "118204" {
		return 100, nil
	}
	return 0, admin.ErrUnauthorized
}

type contractDraftValidator struct{}

func (contractDraftValidator) ValidateDraftYAML(string) entities.DraftTestReport {
	return entities.DraftTestReport{
		Valid:              true,
		FixturesPassed:     1,
		ClusterSampleMatch: 3,
	}
}

type contractBundlePublisher struct{}

func (contractBundlePublisher) PublishFromDrafts(context.Context, []entities.TemplateDraft, int) (string, string, error) {
	return "catalog-2026a", "8f2c410b", nil
}

type contractAIAdmin struct{}

func (contractAIAdmin) ListClusterSamples(context.Context, string, int) ([]admin.ClusterSample, error) {
	return []admin.ClusterSample{
		{SkeletonText: "بانک صادرات: برداشت [مبلغ] ریال", ShapeKey: "k1", SeenCount: 7},
	}, nil
}
func (contractAIAdmin) RejectProposal(context.Context, string, string) error { return nil }
func (contractAIAdmin) GetQualityStats(context.Context, int) (*admin.QualityStats, error) {
	return &admin.QualityStats{
		WindowDays:       1,
		TotalPredictions: 18250,
		Level1ShareBP:    4400,
		Level2ShareBP:    2800,
		Level3ShareBP:    1450,
		Level4ShareBP:    1350,
		CalibratedAccBP:  9420,
		LLMCostCents:     142,
		GeneratedAt:      "2026-11-15T15:00:00Z",
	}, nil
}

func TestAdminAPI_OpenAPIContract(t *testing.T) {
	_, thisFile, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("runtime.Caller failed")
	}
	specPath := filepath.Join(filepath.Dir(thisFile), "..", "..", "api", "openapi.yaml")
	loader := openapi3.NewLoader()
	doc, err := loader.LoadFromFile(specPath)
	if err != nil {
		t.Fatalf("load openapi.yaml: %v", err)
	}
	if err := doc.Validate(loader.Context); err != nil {
		t.Fatalf("validate openapi.yaml: %v", err)
	}
	doc.Servers = nil
	specRouter, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("gorillamux router: %v", err)
	}

	adminID, _ := uuidv7.Parse("0193a1b2-0000-7000-8000-000000000001")
	propID, _ := uuidv7.Parse("0193d000-0000-7000-8000-000000000301")
	now := time.Date(2026, 12, 20, 12, 0, 0, 0, time.UTC)
	matchRate := 9980
	repo := &contractAdminRepo{
		activeVer: 42,
		creds: map[uuidv7.UUID]*entities.AdminCredential{
			adminID: {
				UserID:      adminID,
				Email:       "ops@smartfinance.ir",
				TOTPSeedEnc: []byte("seed"),
				Permissions: []string{"catalog_publisher"},
			},
		},
		drafts: make(map[uuidv7.UUID]*entities.TemplateDraft),
		proposals: map[uuidv7.UUID]*entities.TemplateProposal{
			propID: {
				ID:              propID,
				ClusterID:       "cluster-1",
				BankID:          "bank-saderat",
				ProposedPattern: `^خرید (?P<amount>[0-9]+)$`,
				ProposedYAML:    "id: saderat_v1\nbank_id: bank-saderat\npattern: '^خرید (?P<amount>[0-9]+)$'\nfixtures: []\n",
				ClusterDevices:  5,
				Status:          "open",
				ProvenanceJSON:  []byte(`{"model_id":"m1","prompt_version":"v1","calibrated_confidence_bp":9100}`),
				CreatedAt:       now,
			},
		},
		bundles: []entities.AdminBundleSummary{
			{Version: 42, TaxonomyVersion: 1, KeyID: "catalog-2026a", SHA256: "8f2c410b", PublishedAt: now},
		},
		summaries: []entities.AdminTemplateSummary{
			{TemplateID: "saman_debit_v2", BankID: "bank-saman", BundleVersion: 2, FixtureCount: 48, MatchRateBP: &matchRate},
		},
	}
	studioSvc := admin.NewStudioService(repo, contractDraftValidator{}, contractBundlePublisher{}, contractTOTP{}, contractSeedCipher{}, nil, func() time.Time { return now })
	propSvc := admin.NewProposalService(repo, nil, contractAIAdmin{}, nil, func() time.Time { return now })
	router := routes.SetupRouter(routes.RouterConfig{
		Env:                "local",
		AdminStudioCtrl:    v1.NewAdminStudioController(studioSvc),
		AdminProposalsCtrl: v1.NewAdminProposalsController(propSvc),
		AdminTokenVerifier: contractAdminTokenVerifier{},
	})

	validateExchange := func(method, target string, body []byte, token string, wantStatus int, validateReq bool) *httptest.ResponseRecorder {
		t.Helper()
		var reqBody []byte
		if body != nil {
			reqBody = append([]byte(nil), body...)
		}
		req := httptest.NewRequest(method, target, bytes.NewReader(reqBody))
		if body != nil {
			req.Header.Set("Content-Type", "application/json")
		}
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
		if w.Code != wantStatus {
			t.Fatalf("%s %s: status = %d, want %d; body=%s", method, target, w.Code, wantStatus, w.Body.String())
		}

		// Rebuild request with original body for OpenAPI validation.
		oReq := httptest.NewRequest(method, target, bytes.NewReader(body))
		if body != nil {
			oReq.Header.Set("Content-Type", "application/json")
		}
		if token != "" {
			oReq.Header.Set("Authorization", "Bearer "+token)
		}
		route, pathParams, err := specRouter.FindRoute(oReq)
		if err != nil {
			t.Fatalf("FindRoute %s %s: %v", method, target, err)
		}
		reqInput := &openapi3filter.RequestValidationInput{
			Request:    oReq,
			PathParams: pathParams,
			Route:      route,
			Options: &openapi3filter.Options{
				AuthenticationFunc: openapi3filter.NoopAuthenticationFunc,
			},
		}
		if validateReq {
			if err := openapi3filter.ValidateRequest(loader.Context, reqInput); err != nil {
				t.Fatalf("ValidateRequest %s %s: %v\nbody=%s", method, target, err, string(body))
			}
		}
		respInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: reqInput,
			Status:                 w.Code,
			Header:                 w.Header(),
			Body:                   http.NoBody,
		}
		if w.Body.Len() > 0 {
			respInput.SetBodyBytes(w.Body.Bytes())
		}
		if err := openapi3filter.ValidateResponse(loader.Context, respInput); err != nil {
			t.Fatalf("ValidateResponse %s %s (%d): %v\nbody=%s", method, target, w.Code, err, w.Body.String())
		}
		return w
	}

	// Templates & bundles
	validateExchange(http.MethodGet, "/admin/v1/templates", nil, "publisher-tok", http.StatusOK, true)
	validateExchange(http.MethodGet, "/admin/v1/bundles", nil, "publisher-tok", http.StatusOK, true)

	// Drafts lifecycle
	validateExchange(http.MethodGet, "/admin/v1/template-drafts", nil, "publisher-tok", http.StatusOK, true)
	validateExchange(http.MethodPost, "/admin/v1/template-drafts", []byte(`{"source":"empty"}`), "publisher-tok", http.StatusUnprocessableEntity, false)

	createdRec := validateExchange(http.MethodPost, "/admin/v1/template-drafts", []byte(`{"source":"empty","bank_id":"bank-mellat"}`), "publisher-tok", http.StatusCreated, true)
	var created struct {
		ID      string `json:"id"`
		Version int    `json:"version"`
		YAML    string `json:"yaml"`
	}
	if err := json.Unmarshal(createdRec.Body.Bytes(), &created); err != nil {
		t.Fatalf("unmarshal created draft: %v", err)
	}
	validateExchange(http.MethodGet, "/admin/v1/template-drafts/"+created.ID, nil, "publisher-tok", http.StatusOK, true)
	missingID := "0193d000-0000-7000-8000-000000000999"
	validateExchange(http.MethodGet, "/admin/v1/template-drafts/"+missingID, nil, "publisher-tok", http.StatusNotFound, true)

	// Create draft from proposal
	propDraftBody := []byte(`{"source":"proposal","proposal_id":"` + propID.String() + `"}`)
	validateExchange(http.MethodPost, "/admin/v1/template-drafts", propDraftBody, "publisher-tok", http.StatusCreated, true)

	// Test draft (:test action)
	validateExchange(http.MethodPost, "/admin/v1/template-drafts/"+created.ID+":test", nil, "publisher-tok", http.StatusOK, true)

	// Update draft (200 and 409)
	updBody, _ := json.Marshal(map[string]any{"version": created.Version + 1, "yaml": created.YAML})
	validateExchange(http.MethodPut, "/admin/v1/template-drafts/"+created.ID, updBody, "publisher-tok", http.StatusOK, true)
	staleBody, _ := json.Marshal(map[string]any{"version": 1, "yaml": created.YAML})
	validateExchange(http.MethodPut, "/admin/v1/template-drafts/"+created.ID, staleBody, "publisher-tok", http.StatusConflict, true)

	// Publish bundle (403 without catalog_publisher, 201 with it)
	pubBody, _ := json.Marshal(map[string]any{
		"draft_ids":               []string{created.ID},
		"totp":                    "118204",
		"expected_active_version": 42,
	})
	validateExchange(http.MethodPost, "/admin/v1/bundles:publish", pubBody, "viewer-tok", http.StatusForbidden, true)
	validateExchange(http.MethodPost, "/admin/v1/bundles:publish", pubBody, "publisher-tok", http.StatusCreated, true)

	// Delete draft
	validateExchange(http.MethodDelete, "/admin/v1/template-drafts/"+created.ID, nil, "publisher-tok", http.StatusNoContent, true)

	// Proposals & samples & :reject
	validateExchange(http.MethodGet, "/admin/v1/proposals", nil, "publisher-tok", http.StatusOK, true)
	validateExchange(http.MethodGet, "/admin/v1/proposals/"+propID.String()+"/samples", nil, "publisher-tok", http.StatusOK, true)
	validateExchange(http.MethodGet, "/admin/v1/proposals/"+missingID+"/samples", nil, "publisher-tok", http.StatusNotFound, true)
	validateExchange(http.MethodPost, "/admin/v1/proposals/"+propID.String()+":reject", []byte(`{"reason":"duplicate cluster"}`), "publisher-tok", http.StatusNoContent, true)

	// Quality (401 without token, 200 with window=24h)
	validateExchange(http.MethodGet, "/admin/v1/quality?window=24h", nil, "", http.StatusUnauthorized, true)
	validateExchange(http.MethodGet, "/admin/v1/quality?window=24h", nil, "publisher-tok", http.StatusOK, true)

	_ = strings.TrimSpace("")
}
