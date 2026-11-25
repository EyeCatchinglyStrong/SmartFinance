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

// AIAdminClient abstracts gRPC calls to the AI service for cluster samples, proposal rejection, and quality stats.
type AIAdminClient interface {
	ListClusterSamples(ctx context.Context, clusterID string, limit int) ([]ClusterSample, error)
	RejectProposal(ctx context.Context, clusterID, reason string) error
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
	samples, err := s.ai.ListClusterSamples(ctx, p.ClusterID, 20)
	if err != nil {
		return nil, fmt.Errorf("%w: %v", ErrAIUnavailable, err)
	}
	return samples, nil
}

func (s *ProposalService) RejectProposal(ctx context.Context, actorID, proposalID uuidv7.UUID, reason string) error {
	p, err := s.repo.GetProposal(ctx, proposalID)
	if err != nil {
		return err
	}
	if s.ai != nil {
		if err := s.ai.RejectProposal(ctx, p.ClusterID, reason); err != nil {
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

// TemplateProposedEvent represents the RabbitMQ event payload emitted by AI induction.
type TemplateProposedEvent struct {
	ProposalID      string          `json:"proposal_id"`
	ClusterID       string          `json:"cluster_id"`
	BankID          string          `json:"bank_id"`
	BaseTemplateID  *string         `json:"base_template_id,omitempty"`
	CurrentPattern  *string         `json:"current_pattern,omitempty"`
	ProposedPattern string          `json:"proposed_pattern"`
	ProposedYAML    string          `json:"proposed_yaml"`
	ClusterDevices  int             `json:"cluster_devices"`
	Provenance      json.RawMessage `json:"provenance"`
}

// HandleTemplateProposed processes a template.proposed event idempotently via processed_events.
func (s *ProposalService) HandleTemplateProposed(ctx context.Context, eventID uuidv7.UUID, raw []byte) error {
	var ev TemplateProposedEvent
	if err := json.Unmarshal(raw, &ev); err != nil {
		return fmt.Errorf("malformed template.proposed payload: %w", err)
	}
	if ev.ClusterID == "" || ev.BankID == "" || ev.ProposedPattern == "" || ev.ProposedYAML == "" {
		return errors.New("malformed template.proposed payload: missing required fields")
	}
	propID := uuidv7.New()
	if ev.ProposalID != "" {
		parsed, err := uuidv7.Parse(ev.ProposalID)
		if err != nil {
			return fmt.Errorf("malformed proposal_id: %w", err)
		}
		propID = parsed
	}
	if s.processed != nil {
		exists, err := s.processed.Exists(ctx, eventID.String(), "template_proposed")
		if err != nil {
			return err
		}
		if exists {
			return nil
		}
		if err := s.processed.Record(ctx, eventID.String(), "template_proposed"); err != nil {
			return err
		}
	}
	prov := ev.Provenance
	if len(prov) == 0 {
		prov = []byte(`{}`)
	}
	return s.repo.UpsertProposal(ctx, &entities.TemplateProposal{
		ID:              propID,
		ClusterID:       ev.ClusterID,
		BankID:          ev.BankID,
		BaseTemplateID:  ev.BaseTemplateID,
		CurrentPattern:  ev.CurrentPattern,
		ProposedPattern: ev.ProposedPattern,
		ProposedYAML:    ev.ProposedYAML,
		ClusterDevices:  ev.ClusterDevices,
		ProvenanceJSON:  prov,
		Status:          "open",
		CreatedAt:       s.now().UTC(),
	})
}
