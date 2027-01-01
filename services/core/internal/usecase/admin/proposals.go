package admin

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

var ErrAIUnavailable = errors.New("ai service unavailable")

// ClusterSample represents an anonymized skeleton sample in a cluster (no raw SMS, no user IDs).
type ClusterSample struct {
	SkeletonText string `json:"skeleton_text"`
	ShapeKey     string `json:"shape_key"`
	SeenCount    int    `json:"seen_count"`
}

// QualityStats represents aggregate AI classification quality metrics (INV-9: no per-user content).
type QualityStats struct {
	WindowDays          int     `json:"window_days"`
	TotalPredictions    int64   `json:"total_predictions"`
	Level1ShareBP       int     `json:"level1_share_bp"`
	Level2ShareBP       int     `json:"level2_share_bp"`
	Level3ShareBP       int     `json:"level3_share_bp"`
	Level4ShareBP       int     `json:"level4_share_bp"`
	CalibratedAccBP     int     `json:"calibrated_accuracy_bp"`
	LLMCostCents        int64   `json:"llm_cost_cents"`
	FeedbackCorrections int64   `json:"feedback_corrections"`
	PIIHitsSkeleton     int64   `json:"pii_hits_skeleton"`
	GeneratedAt         string  `json:"generated_at"`
	Warning             *string `json:"warning,omitempty"`
}

// maxClusterSamples is the highest limit ListClusterSamplesRequest allows.
const maxClusterSamples = 10

// AIAdminClient abstracts gRPC calls to the AI service for cluster samples, proposal rejection, and quality stats.
type AIAdminClient interface {
	ListClusterSamples(ctx context.Context, clusterID string, limit int) ([]ClusterSample, error)
	// RejectProposal takes the id the AI service gave the proposal. It finds the cluster by it.
	RejectProposal(ctx context.Context, proposalID, reason string) error
	GetQualityStats(ctx context.Context, windowDays int) (*QualityStats, error)
}

// ProposalService manages AI-induced template proposals and quality metrics.
type ProposalService struct {
	repo      portpg.AdminRepository
	processed portpg.ProcessedEventRepository
	ai        AIAdminClient
	audit     portpg.AuditLogRepository
	now       func() time.Time
}

func NewProposalService(
	repo portpg.AdminRepository,
	processed portpg.ProcessedEventRepository,
	ai AIAdminClient,
	audit portpg.AuditLogRepository,
	now func() time.Time,
) *ProposalService {
	if now == nil {
		now = time.Now
	}
	return &ProposalService{
		repo:      repo,
		processed: processed,
		ai:        ai,
		audit:     audit,
		now:       now,
	}
}

func (s *ProposalService) ListProposals(ctx context.Context, status string, limit int) ([]entities.TemplateProposal, error) {
	return s.repo.ListProposals(ctx, status, limit)
}

func (s *ProposalService) GetSamples(ctx context.Context, proposalID uuidv7.UUID) ([]ClusterSample, error) {
	p, err := s.repo.GetProposal(ctx, proposalID)
	if err != nil {
		return nil, err
	}
	if s.ai == nil {
		return nil, ErrAIUnavailable
	}
	samples, err := s.ai.ListClusterSamples(ctx, p.ClusterID, maxClusterSamples)
	if err != nil {
		return nil, fmt.Errorf("%w: %v", ErrAIUnavailable, err)
	}
	return samples, nil
}

func (s *ProposalService) RejectProposal(ctx context.Context, actorID, proposalID uuidv7.UUID, reason string) error {
	if _, err := s.repo.GetProposal(ctx, proposalID); err != nil {
		return err
	}
	if s.ai != nil {
		if err := s.ai.RejectProposal(ctx, proposalID.String(), reason); err != nil {
			return fmt.Errorf("%w: %v", ErrAIUnavailable, err)
		}
	}
	var rPtr *string
	if reason != "" {
		rPtr = &reason
	}
	if err := s.repo.UpdateProposalStatus(ctx, proposalID, "rejected", rPtr); err != nil {
		return err
	}
	if s.audit != nil {
		_ = s.audit.Append(ctx, &entities.AuditEntry{
			OccurredAt: s.now().UTC(),
			ActorType:  enums.ActorTypeAdmin,
			ActorID:    &actorID,
			Action:     "admin.proposal.reject",
			Meta:       []byte(fmt.Sprintf(`{"proposal_id":%q}`, proposalID.String())),
		})
	}
	return nil
}

func (s *ProposalService) GetQuality(ctx context.Context, windowDays int) (*QualityStats, error) {
	if windowDays <= 0 {
		windowDays = 7
	}
	if s.ai == nil {
		return nil, ErrAIUnavailable
	}
	stats, err := s.ai.GetQualityStats(ctx, windowDays)
	if err != nil {
		return nil, fmt.Errorf("%w: %v", ErrAIUnavailable, err)
	}
	return stats, nil
}

// TemplateProposedEvent is the protojson form of smartfinance.ai.v1.TemplateProposed.
type TemplateProposedEvent struct {
	ProposalID      string `json:"proposalId"`
	ClusterID       string `json:"clusterId"`
	BankID          string `json:"bankId"`
	BaseTemplateID  string `json:"baseTemplateId"` // empty for a new template
	ProposedPattern string `json:"proposedPattern"`
	ProposedYAML    string `json:"proposedYaml"`
	ClusterDevices  int    `json:"clusterDevices"`
	Provenance      struct {
		Level                  string `json:"level"`
		ModelID                string `json:"modelId"`
		PromptVersion          string `json:"promptVersion"`
		CalibratedConfidenceBP int    `json:"calibratedConfidenceBp"`
	} `json:"provenance"`
}

// storedProvenance is what core.template_proposals keeps and the admin API shows (INV-6).
type storedProvenance struct {
	Level                  string `json:"level"`
	ModelID                string `json:"model_id"`
	PromptVersion          string `json:"prompt_version"`
	CalibratedConfidenceBP int    `json:"calibrated_confidence_bp"`
}

// HandleTemplateProposed stores the proposal of a template.proposed event. The broker may
// deliver an event twice: storing a proposal again changes nothing, and the event is marked
// as processed only once the proposal is stored, so a failure in between is retried.
func (s *ProposalService) HandleTemplateProposed(ctx context.Context, eventID uuidv7.UUID, raw []byte) error {
	var ev TemplateProposedEvent
	if err := json.Unmarshal(raw, &ev); err != nil {
		return fmt.Errorf("malformed template.proposed payload: %w", err)
	}
	if ev.ProposalID == "" || ev.ClusterID == "" || ev.BankID == "" || ev.ProposedPattern == "" || ev.ProposedYAML == "" {
		return errors.New("malformed template.proposed payload: missing required fields")
	}
	proposalID, err := uuidv7.Parse(ev.ProposalID)
	if err != nil {
		return fmt.Errorf("malformed proposal_id: %w", err)
	}
	if s.processed != nil {
		seen, err := s.processed.Exists(ctx, eventID.String(), "template_proposed")
		if err != nil {
			return err
		}
		if seen {
			return nil
		}
	}
	provenance, err := json.Marshal(storedProvenance(ev.Provenance))
	if err != nil {
		return fmt.Errorf("encode provenance: %w", err)
	}
	var baseTemplateID *string
	if ev.BaseTemplateID != "" {
		baseTemplateID = &ev.BaseTemplateID
	}
	if err := s.repo.UpsertProposal(ctx, &entities.TemplateProposal{
		ID:              proposalID,
		ClusterID:       ev.ClusterID,
		BankID:          ev.BankID,
		BaseTemplateID:  baseTemplateID,
		ProposedPattern: ev.ProposedPattern,
		ProposedYAML:    ev.ProposedYAML,
		ClusterDevices:  ev.ClusterDevices,
		ProvenanceJSON:  provenance,
		Status:          "open",
		CreatedAt:       s.now().UTC(),
	}); err != nil {
		return err
	}
	if s.processed == nil {
		return nil
	}
	return s.processed.Record(ctx, eventID.String(), "template_proposed")
}
