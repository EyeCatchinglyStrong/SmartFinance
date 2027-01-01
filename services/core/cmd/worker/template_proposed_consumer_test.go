package main

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/stretchr/testify/require"
	"google.golang.org/protobuf/encoding/protojson"
	"google.golang.org/protobuf/types/known/timestamppb"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

type stubProcessedRepo struct {
	mu   sync.Mutex
	seen map[string]struct{}
}

func (s *stubProcessedRepo) Exists(_ context.Context, eventID, consumer string) (bool, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	_, ok := s.seen[consumer+"|"+eventID]
	return ok, nil
}

func (s *stubProcessedRepo) Record(_ context.Context, eventID, consumer string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.seen[consumer+"|"+eventID] = struct{}{}
	return nil
}

type stubProposalRepo struct {
	mu        sync.Mutex
	proposals []entities.TemplateProposal
}

func (s *stubProposalRepo) GetCredentialByEmail(context.Context, string) (*entities.AdminCredential, error) {
	return nil, nil
}
func (s *stubProposalRepo) GetCredentialByUserID(context.Context, uuidv7.UUID) (*entities.AdminCredential, error) {
	return nil, nil
}
func (s *stubProposalRepo) UpsertCredential(context.Context, uuidv7.UUID, string, string, []byte, []string, bool) error {
	return nil
}
func (s *stubProposalRepo) DeleteCredentialByEmail(context.Context, string) error { return nil }
func (s *stubProposalRepo) RecordLoginFailure(context.Context, uuidv7.UUID, int, time.Duration, time.Time) (int, *time.Time, error) {
	return 0, nil, nil
}
func (s *stubProposalRepo) RecordLoginSuccess(context.Context, uuidv7.UUID, int64, time.Time) error {
	return nil
}
func (s *stubProposalRepo) UpdatePassword(context.Context, uuidv7.UUID, string, time.Time) error {
	return nil
}
func (s *stubProposalRepo) ListTemplateSummaries(context.Context, int, time.Time) ([]entities.AdminTemplateSummary, int, error) {
	return nil, 0, nil
}
func (s *stubProposalRepo) ListBundles(context.Context, int) ([]entities.AdminBundleSummary, error) {
	return nil, nil
}
func (s *stubProposalRepo) GetActiveBundleVersion(context.Context) (int, error) { return 0, nil }
func (s *stubProposalRepo) CreateDraft(context.Context, *entities.TemplateDraft) error {
	return nil
}
func (s *stubProposalRepo) GetDraft(context.Context, uuidv7.UUID) (*entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubProposalRepo) ListDrafts(context.Context, int) ([]entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubProposalRepo) UpdateDraft(context.Context, uuidv7.UUID, int, string, []byte, uuidv7.UUID, time.Time) (*entities.TemplateDraft, error) {
	return nil, nil
}
func (s *stubProposalRepo) DeleteDraft(context.Context, uuidv7.UUID) error { return nil }
func (s *stubProposalRepo) MarkDraftPublished(context.Context, uuidv7.UUID, int, time.Time) error {
	return nil
}
func (s *stubProposalRepo) ListProposals(context.Context, string, int) ([]entities.TemplateProposal, error) {
	return nil, nil
}
func (s *stubProposalRepo) GetProposal(context.Context, uuidv7.UUID) (*entities.TemplateProposal, error) {
	return nil, nil
}
func (s *stubProposalRepo) UpsertProposal(_ context.Context, p *entities.TemplateProposal) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.proposals = append(s.proposals, *p)
	return nil
}
func (s *stubProposalRepo) UpdateProposalStatus(context.Context, uuidv7.UUID, string, *string) error {
	return nil
}
func (s *stubProposalRepo) InsertParseStat(context.Context, *entities.TemplateParseStat) error {
	return nil
}

// proposedData is the data of a template.proposed event as the AI service writes
// it: the protojson form of the contract's message.
func proposedData(t *testing.T, change func(*aiv1.TemplateProposed)) []byte {
	t.Helper()
	msg := &aiv1.TemplateProposed{
		ProposalId:      uuidv7.New().String(),
		ClusterId:       "c1",
		BankId:          "bank-mellat",
		ProposedPattern: "^x$",
		ProposedYaml:    "id: x",
		ClusterDevices:  3,
		Provenance: &aiv1.Provenance{
			Level:                  aiv1.Level_LEVEL_LLM,
			ModelId:                "model-x",
			PromptVersion:          "induce_template@2",
			CalibratedConfidenceBp: 9100,
		},
		CreatedAt: timestamppb.New(time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)),
	}
	if change != nil {
		change(msg)
	}
	data, err := protojson.Marshal(msg)
	require.NoError(t, err)
	return data
}

func TestTemplateProposedConsumer_ReadsTheContract(t *testing.T) {
	repo := &stubProposalRepo{}
	svc := admin.NewProposalService(repo, &stubProcessedRepo{seen: map[string]struct{}{}}, nil, nil, nil)
	consumer := NewTemplateProposedConsumer(svc)
	id, base := uuidv7.New().String(), "bank-mellat.withdrawal.v1"

	body := proposedData(t, func(m *aiv1.TemplateProposed) { m.ProposalId, m.BaseTemplateId = id, base })
	require.NoError(t, consumer.HandleMessage(context.Background(), uuidv7.New().String(), body))

	require.Len(t, repo.proposals, 1)
	got := repo.proposals[0]
	require.Equal(t, id, got.ID.String())
	require.Equal(t, "c1", got.ClusterID)
	require.Equal(t, "bank-mellat", got.BankID)
	require.Equal(t, &base, got.BaseTemplateID)
	require.Equal(t, "^x$", got.ProposedPattern)
	require.Equal(t, "id: x", got.ProposedYAML)
	require.Equal(t, 3, got.ClusterDevices)
	require.Equal(t, "open", got.Status)
	// The names the admin API reads (INV-6).
	require.JSONEq(t, `{"level":"LEVEL_LLM","model_id":"model-x","prompt_version":"induce_template@2","calibrated_confidence_bp":9100}`, string(got.ProvenanceJSON))
}

func TestTemplateProposedConsumer_NewTemplateHasNoBase(t *testing.T) {
	repo := &stubProposalRepo{}
	svc := admin.NewProposalService(repo, &stubProcessedRepo{seen: map[string]struct{}{}}, nil, nil, nil)

	err := NewTemplateProposedConsumer(svc).HandleMessage(context.Background(), uuidv7.New().String(), proposedData(t, nil))

	require.NoError(t, err)
	require.Len(t, repo.proposals, 1)
	require.Nil(t, repo.proposals[0].BaseTemplateID)
}

func TestTemplateProposedConsumer_IncompleteEventGoesToTheDLQ(t *testing.T) {
	for name, change := range map[string]func(*aiv1.TemplateProposed){
		"no proposal id": func(m *aiv1.TemplateProposed) { m.ProposalId = "" },
		"no cluster":     func(m *aiv1.TemplateProposed) { m.ClusterId = "" },
		"no bank":        func(m *aiv1.TemplateProposed) { m.BankId = "" },
		"no pattern":     func(m *aiv1.TemplateProposed) { m.ProposedPattern = "" },
		"no yaml":        func(m *aiv1.TemplateProposed) { m.ProposedYaml = "" },
	} {
		t.Run(name, func(t *testing.T) {
			repo := &stubProposalRepo{}
			svc := admin.NewProposalService(repo, &stubProcessedRepo{seen: map[string]struct{}{}}, nil, nil, nil)

			err := NewTemplateProposedConsumer(svc).HandleMessage(context.Background(), uuidv7.New().String(), proposedData(t, change))

			require.Error(t, err)
			require.Empty(t, repo.proposals)
		})
	}
}

func TestTemplateProposedConsumer_IdempotentAndDLQ(t *testing.T) {
	proc := &stubProcessedRepo{seen: make(map[string]struct{})}
	repo := &stubProposalRepo{}
	svc := admin.NewProposalService(repo, proc, nil, nil, nil)
	consumer := NewTemplateProposedConsumer(svc)

	evID := uuidv7.New().String()
	body := proposedData(t, nil)

	require.NoError(t, consumer.HandleMessage(context.Background(), evID, body))
	require.Len(t, repo.proposals, 1)

	// Redelivery with same eventID is idempotent.
	require.NoError(t, consumer.HandleMessage(context.Background(), evID, body))
	require.Len(t, repo.proposals, 1)

	// Malformed JSON returns error for DLQ.
	require.Error(t, consumer.HandleMessage(context.Background(), uuidv7.New().String(), []byte(`{bad`)))
}
