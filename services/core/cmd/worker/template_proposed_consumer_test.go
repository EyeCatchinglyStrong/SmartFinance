package main

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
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

func TestTemplateProposedConsumer_IdempotentAndDLQ(t *testing.T) {
	proc := &stubProcessedRepo{seen: make(map[string]struct{})}
	repo := &stubProposalRepo{}
	svc := admin.NewProposalService(repo, proc, nil, nil, nil)
	consumer := NewTemplateProposedConsumer(svc)

	evID := uuidv7.New().String()
	body := []byte(`{"cluster_id":"c1","bank_id":"mellat","proposed_pattern":"^x$","proposed_yaml":"id: x","cluster_devices":3}`)

	require.NoError(t, consumer.HandleMessage(context.Background(), evID, body))
	require.Len(t, repo.proposals, 1)

	// Redelivery with same eventID is idempotent.
	require.NoError(t, consumer.HandleMessage(context.Background(), evID, body))
	require.Len(t, repo.proposals, 1)

	// Malformed JSON returns error for DLQ.
	require.Error(t, consumer.HandleMessage(context.Background(), uuidv7.New().String(), []byte(`{bad`)))
}
