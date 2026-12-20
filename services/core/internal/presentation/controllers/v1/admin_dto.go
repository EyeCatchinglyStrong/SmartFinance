package v1

import (
	"encoding/json"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

type adminTemplateDTO struct {
	TemplateID      string `json:"template_id"`
	BankID          string `json:"bank_id"`
	Version         string `json:"version"`
	MatchRateBP     *int   `json:"match_rate_bp"`
	FixturesPassing int    `json:"fixtures_passing"`
	OpenProposals   int    `json:"open_proposals"`
	NeedsReview     bool   `json:"needs_review"`
}

type adminTemplateListDTO struct {
	BundleVersion int                `json:"bundle_version"`
	BundleSHA256  string             `json:"bundle_sha256"`
	KeyID         string             `json:"key_id"`
	Templates     []adminTemplateDTO `json:"templates"`
}

type fixtureResultDTO struct {
	FixtureID string  `json:"fixture_id"`
	Passed    bool    `json:"passed"`
	Diff      *string `json:"diff"`
}

type draftTestResultDTO struct {
	Passed         bool               `json:"passed"`
	RE2Safe        bool               `json:"re2_safe"`
	Errors         []string           `json:"errors,omitempty"`
	Fixtures       []fixtureResultDTO `json:"fixtures"`
	SamplesMatched int                `json:"samples_matched"`
	SamplesTotal   int                `json:"samples_total"`
}

type templateDraftDTO struct {
	ID             string              `json:"id"`
	BankID         string              `json:"bank_id"`
	BaseTemplateID *string             `json:"base_template_id"`
	ProposalID     *string             `json:"proposal_id"`
	YAML           string              `json:"yaml"`
	Version        int                 `json:"version"`
	LastTest       *draftTestResultDTO `json:"last_test"`
	UpdatedAt      string              `json:"updated_at"`
}

type proposalProvenanceDTO struct {
	ModelID                string `json:"model_id"`
	PromptVersion          string `json:"prompt_version"`
	CalibratedConfidenceBP int    `json:"calibrated_confidence_bp"`
}

type templateProposalDTO struct {
	ID              string                `json:"id"`
	BankID          string                `json:"bank_id"`
	BaseTemplateID  *string               `json:"base_template_id"`
	CurrentPattern  *string               `json:"current_pattern"`
	ProposedPattern string                `json:"proposed_pattern"`
	ClusterDevices  int                   `json:"cluster_devices"`
	Status          string                `json:"status"`
	Provenance      proposalProvenanceDTO `json:"provenance"`
	CreatedAt       string                `json:"created_at"`
}

type bundleInfoDTO struct {
	Version       int     `json:"version"`
	SHA256        string  `json:"sha256"`
	KeyID         string  `json:"key_id"`
	PublishedAt   string  `json:"published_at"`
	PublishedBy   *string `json:"published_by"`
	TemplateCount int     `json:"template_count"`
}

type proposalSampleDTO struct {
	SkeletonText string `json:"skeleton_text"`
	DeviceCount  int    `json:"device_count"`
}

type qualityLevelDTO struct {
	Level   string `json:"level"`
	ShareBP int    `json:"share_bp"`
}

type qualityBucketDTO struct {
	MinBP   int `json:"min_bp"`
	MaxBP   int `json:"max_bp"`
	ShareBP int `json:"share_bp"`
}

type qualityStatsDTO struct {
	Healthy              bool               `json:"healthy"`
	CalibratedAccuracyBP int                `json:"calibrated_accuracy_bp"`
	P95LatencyMS         int                `json:"p95_latency_ms"`
	OfflineResolvedBP    int                `json:"offline_resolved_bp"`
	LLMCostUSDCents      string             `json:"llm_cost_usd_cents"`
	LLMShareBP           int                `json:"llm_share_bp"`
	Levels               []qualityLevelDTO  `json:"levels"`
	Buckets              []qualityBucketDTO `json:"buckets"`
	PredictionsTotal     int64              `json:"predictions_total"`
	GeneratedAt          string             `json:"generated_at"`
}

func formatRFC3339(t time.Time) string {
	if t.IsZero() {
		return time.Now().UTC().Format(time.RFC3339)
	}
	return t.UTC().Format(time.RFC3339)
}

func toAdminTemplateListDTO(items []entities.AdminTemplateSummary, bundleVer int, bundleSHA, keyID string) adminTemplateListDTO {
	out := make([]adminTemplateDTO, 0, len(items))
	for _, t := range items {
		out = append(out, adminTemplateDTO{
			TemplateID:      t.TemplateID,
			BankID:          t.BankID,
			Version:         fmt.Sprintf("%d.0", t.BundleVersion),
			MatchRateBP:     t.MatchRateBP,
			FixturesPassing: t.FixtureCount,
			OpenProposals:   t.OpenProposals,
			NeedsReview:     t.NeedsReview,
		})
	}
	return adminTemplateListDTO{
		BundleVersion: bundleVer,
		BundleSHA256:  bundleSHA,
		KeyID:         keyID,
		Templates:     out,
	}
}

func toDraftTestResultDTO(rep entities.DraftTestReport) draftTestResultDTO {
	re2Safe := true
	for _, msg := range rep.Errors {
		lower := strings.ToLower(msg)
		if strings.Contains(lower, "re2") || strings.Contains(lower, "regex") || strings.Contains(lower, "pattern") {
			re2Safe = false
			break
		}
	}
	fixtures := make([]fixtureResultDTO, 0, rep.FixturesPassed+len(rep.FailedFixtureIDs))
	for i := 1; i <= rep.FixturesPassed; i++ {
		fixtures = append(fixtures, fixtureResultDTO{
			FixtureID: fmt.Sprintf("fixture_%02d", i),
			Passed:    true,
			Diff:      nil,
		})
	}
	for _, fid := range rep.FailedFixtureIDs {
		fixtures = append(fixtures, fixtureResultDTO{
			FixtureID: fid,
			Passed:    false,
			Diff:      nil,
		})
	}
	return draftTestResultDTO{
		Passed:         rep.Valid,
		RE2Safe:        re2Safe,
		Errors:         rep.Errors,
		Fixtures:       fixtures,
		SamplesMatched: rep.ClusterSampleMatch,
		SamplesTotal:   rep.ClusterSampleMatch,
	}
}

func toTemplateDraftDTO(d *entities.TemplateDraft) templateDraftDTO {
	var propID *string
	if d.ProposalID != nil {
		s := d.ProposalID.String()
		propID = &s
	}
	var lastTest *draftTestResultDTO
	if len(d.LastTestJSON) > 0 {
		var rep entities.DraftTestReport
		if err := json.Unmarshal(d.LastTestJSON, &rep); err == nil {
			dto := toDraftTestResultDTO(rep)
			lastTest = &dto
		}
	}
	return templateDraftDTO{
		ID:             d.ID.String(),
		BankID:         d.BankID,
		BaseTemplateID: d.BaseTemplateID,
		ProposalID:     propID,
		YAML:           d.YAML,
		Version:        d.Version,
		LastTest:       lastTest,
		UpdatedAt:      formatRFC3339(d.UpdatedAt),
	}
}

func toTemplateProposalDTO(p entities.TemplateProposal) templateProposalDTO {
	prov := proposalProvenanceDTO{}
	if len(p.ProvenanceJSON) > 0 {
		_ = json.Unmarshal(p.ProvenanceJSON, &prov)
	}
	return templateProposalDTO{
		ID:              p.ID.String(),
		BankID:          p.BankID,
		BaseTemplateID:  p.BaseTemplateID,
		CurrentPattern:  p.CurrentPattern,
		ProposedPattern: p.ProposedPattern,
		ClusterDevices:  p.ClusterDevices,
		Status:          p.Status,
		Provenance:      prov,
		CreatedAt:       formatRFC3339(p.CreatedAt),
	}
}

func toBundleInfoDTO(b entities.AdminBundleSummary) bundleInfoDTO {
	return bundleInfoDTO{
		Version:       b.Version,
		SHA256:        b.SHA256,
		KeyID:         b.KeyID,
		PublishedAt:   formatRFC3339(b.PublishedAt),
		PublishedBy:   nil,
		TemplateCount: 0,
	}
}

func toQualityStatsDTO(s *admin.QualityStats) qualityStatsDTO {
	genAt := strings.TrimSpace(s.GeneratedAt)
	if genAt == "" {
		genAt = time.Now().UTC().Format(time.RFC3339)
	}
	offline := s.Level1ShareBP + s.Level2ShareBP + s.Level3ShareBP
	return qualityStatsDTO{
		Healthy:              s.Warning == nil,
		CalibratedAccuracyBP: s.CalibratedAccBP,
		P95LatencyMS:         0,
		OfflineResolvedBP:    offline,
		LLMCostUSDCents:      strconv.FormatInt(s.LLMCostCents, 10),
		LLMShareBP:           s.Level4ShareBP,
		Levels: []qualityLevelDTO{
			{Level: "rules", ShareBP: s.Level1ShareBP},
			{Level: "user_cache", ShareBP: s.Level2ShareBP},
			{Level: "retrieval", ShareBP: s.Level3ShareBP},
			{Level: "llm", ShareBP: s.Level4ShareBP},
		},
		Buckets:          []qualityBucketDTO{},
		PredictionsTotal: s.TotalPredictions,
		GeneratedAt:      genAt,
	}
}
