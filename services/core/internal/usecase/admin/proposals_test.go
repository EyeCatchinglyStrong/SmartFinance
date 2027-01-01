package admin

import (
	"context"
	"errors"
	"testing"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// proposedJSON is the data of a template.proposed event in protojson.
func proposedJSON(id uuidv7.UUID) string {
	return `{"proposalId":"` + id.String() + `","clusterId":"c1","bankId":"bank-mellat",` +
		`"proposedPattern":"^x$","proposedYaml":"id: x","clusterDevices":3,` +
		`"provenance":{"level":"LEVEL_LLM","modelId":"m","promptVersion":"p@1","calibratedConfidenceBp":9000}}`
}

// flakyRepo fails to store the first proposal it gets.
type flakyRepo struct {
	*ucMemRepo
	failures int
}

func (r *flakyRepo) UpsertProposal(ctx context.Context, p *entities.TemplateProposal) error {
	if r.failures > 0 {
		r.failures--
		return errors.New("database is down")
	}
	return r.ucMemRepo.UpsertProposal(ctx, p)
}

func TestHandleTemplateProposed_AFailedStoreIsRetried(t *testing.T) {
	repo := &flakyRepo{ucMemRepo: newUCMemRepo(), failures: 1}
	svc := NewProposalService(repo, repo, nil, nil, nil)
	event, proposal := uuidv7.New(), uuidv7.New()

	require.Error(t, svc.HandleTemplateProposed(context.Background(), event, []byte(proposedJSON(proposal))))
	require.NoError(t, svc.HandleTemplateProposed(context.Background(), event, []byte(proposedJSON(proposal))))

	_, err := repo.GetProposal(context.Background(), proposal)
	require.NoError(t, err, "the broker delivered it again, so it must be there")
}

// recordingAI remembers what the AI service was asked for.
type recordingAI struct {
	fakeAI
	cluster, rejected string
	limit             int
}

func (a *recordingAI) ListClusterSamples(_ context.Context, clusterID string, limit int) ([]ClusterSample, error) {
	a.cluster, a.limit = clusterID, limit
	return nil, nil
}

func (a *recordingAI) RejectProposal(_ context.Context, proposalID, _ string) error {
	a.rejected = proposalID
	return nil
}

func TestProposalService_AsksTheAIServiceByItsContract(t *testing.T) {
	ctx := context.Background()
	repo, ai, proposal := newUCMemRepo(), &recordingAI{}, uuidv7.New()
	svc := NewProposalService(repo, repo, ai, repo, nil)
	require.NoError(t, svc.HandleTemplateProposed(ctx, uuidv7.New(), []byte(proposedJSON(proposal))))

	_, err := svc.GetSamples(ctx, proposal)
	require.NoError(t, err)
	require.Equal(t, "c1", ai.cluster)
	require.LessOrEqual(t, ai.limit, 10, "ListClusterSamplesRequest.limit is at most 10")

	require.NoError(t, svc.RejectProposal(ctx, uuidv7.New(), proposal, "duplicate"))
	require.Equal(t, proposal.String(), ai.rejected, "RejectProposalRequest takes the proposal, not its cluster")
}
