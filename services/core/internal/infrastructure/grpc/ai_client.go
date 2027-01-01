package grpc

import (
	"context"
	"fmt"
	"math"
	"time"

	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

// Deadlines from 007 T018 and backend-architecture §8.1.
const (
	// ClassifyTimeout bounds ClassifierService.Classify. It sits above the AI
	// service's 6 s per-level timeout so a slow level can still fail over (TD-008).
	ClassifyTimeout = 8 * time.Second
	// KnowledgeTimeout bounds KnowledgeService calls (dictionary delta, search).
	KnowledgeTimeout = 5 * time.Second
)

// AIClientOptions configures an AIClient. Zero values select the defaults.
type AIClientOptions struct {
	// ClassifyTimeout overrides ClassifyTimeout.
	ClassifyTimeout time.Duration
	// KnowledgeTimeout overrides KnowledgeTimeout.
	KnowledgeTimeout time.Duration
	// VoiceTimeout overrides VoiceTimeout.
	VoiceTimeout time.Duration
	// MaxConsecutiveFailures and OpenTimeout tune the breaker (5 and 30 s).
	MaxConsecutiveFailures uint32
	OpenTimeout            time.Duration
	// OnStateChange is called on every breaker transition. The metrics layer
	// uses it for the ai_circuit_state gauge.
	OnStateChange func(name string, from, to State)
}

// AIClient adapts the AI service's Classifier and Knowledge services to the
// ports.AIClassifier, ports.AIKnowledge, ports.AILedgerSearch and
// ports.AIVoiceLabel interfaces. One breaker guards every call but voice: those
// services share a process, so they fail together. Voice also depends on an
// outside speech provider and answers Unavailable when that one is down or not
// configured, which must not stop classification, so it has its own.
type AIClient struct {
	classifier   aiv1.ClassifierServiceClient
	knowledge    aiv1.KnowledgeServiceClient
	induction    aiv1.TemplateInductionServiceClient
	voice        aiv1.VoiceLabelServiceClient
	breaker      *Breaker
	voiceBreaker *Breaker
	clsTimeout   time.Duration
	knTimeout    time.Duration
	voiceTimeout time.Duration
}

var (
	_ ports.AIClassifier   = (*AIClient)(nil)
	_ ports.AIKnowledge    = (*AIClient)(nil)
	_ ports.AILedgerSearch = (*AIClient)(nil)
	_ ports.AIVoiceLabel   = (*AIClient)(nil)
)

// NewAIClient builds an AIClient on the connection of c, so it shares the
// request-id and traceparent propagation and the transport settings.
func NewAIClient(c *Client, opts AIClientOptions) *AIClient {
	cls, kn, vc := opts.ClassifyTimeout, opts.KnowledgeTimeout, opts.VoiceTimeout
	if cls <= 0 {
		cls = ClassifyTimeout
	}
	if kn <= 0 {
		kn = KnowledgeTimeout
	}
	if vc <= 0 {
		vc = VoiceTimeout
	}
	return &AIClient{
		classifier: aiv1.NewClassifierServiceClient(c.Conn()),
		knowledge:  aiv1.NewKnowledgeServiceClient(c.Conn()),
		induction:  aiv1.NewTemplateInductionServiceClient(c.Conn()),
		voice:      aiv1.NewVoiceLabelServiceClient(c.Conn()),
		breaker: NewBreaker(BreakerConfig{
			Name:                   "ai",
			MaxConsecutiveFailures: opts.MaxConsecutiveFailures,
			OpenTimeout:            opts.OpenTimeout,
			IsFailure:              isServiceFailure,
			OnStateChange:          opts.OnStateChange,
		}),
		// No OnStateChange: the ai_circuit_state gauge is about classification.
		voiceBreaker: NewBreaker(BreakerConfig{
			Name:                   "ai-voice",
			MaxConsecutiveFailures: opts.MaxConsecutiveFailures,
			OpenTimeout:            opts.OpenTimeout,
			IsFailure:              isServiceFailure,
		}),
		clsTimeout:   cls,
		knTimeout:    kn,
		voiceTimeout: vc,
	}
}

// BreakerState reports the breaker state for the ai_circuit_state gauge.
func (a *AIClient) BreakerState() State { return a.breaker.State() }

// VoiceBreakerState reports the state of the breaker around voice labelling.
func (a *AIClient) VoiceBreakerState() State { return a.voiceBreaker.State() }

// isServiceFailure counts only outages. InvalidArgument and FailedPrecondition
// describe the request, and a caller that gave up says nothing about the service.
func isServiceFailure(err error) bool {
	switch status.Code(err) {
	case codes.Unavailable, codes.DeadlineExceeded, codes.Internal, codes.Unknown, codes.ResourceExhausted, codes.Aborted:
		return true
	default:
		return false
	}
}

// Classify implements ports.AIClassifier.
func (a *AIClient) Classify(ctx context.Context, taxonomyVersion int, items []ports.ClassifyItem) ([]ports.ClassifyPrediction, error) {
	req := &aiv1.ClassifyRequest{
		TaxonomyVersion: int32(taxonomyVersion),
		RequestId:       RequestIDFromContext(ctx),
		Items:           make([]*aiv1.ClassifyItem, len(items)),
	}
	for i, it := range items {
		req.Items[i] = toProtoItem(it)
	}

	var resp *aiv1.ClassifyResponse
	err := a.breaker.Execute(ctx, func(ctx context.Context) error {
		ctx, cancel := context.WithTimeout(ctx, a.clsTimeout)
		defer cancel()
		var err error
		resp, err = a.classifier.Classify(ctx, req)
		return err
	})
	if err != nil {
		return nil, err
	}
	if len(resp.GetPredictions()) != len(items) {
		return nil, fmt.Errorf("ai classify: got %d predictions for %d items", len(resp.GetPredictions()), len(items))
	}
	out := make([]ports.ClassifyPrediction, len(items))
	for i, p := range resp.GetPredictions() {
		out[i] = fromProtoPrediction(p)
	}
	return out, nil
}

// DictionaryDelta implements ports.AIKnowledge.
func (a *AIClient) DictionaryDelta(ctx context.Context, sinceVersion int64, taxonomyVersion int) (*ports.DictionaryDelta, error) {
	var resp *aiv1.GetDictionaryDeltaResponse
	err := a.breaker.Execute(ctx, func(ctx context.Context) error {
		ctx, cancel := context.WithTimeout(ctx, a.knTimeout)
		defer cancel()
		var err error
		resp, err = a.knowledge.GetDictionaryDelta(ctx, &aiv1.GetDictionaryDeltaRequest{
			SinceVersion:    sinceVersion,
			TaxonomyVersion: int32(taxonomyVersion),
		})
		return err
	})
	if err != nil {
		return nil, err
	}
	out := &ports.DictionaryDelta{
		CurrentVersion: resp.GetCurrentVersion(),
		FullSnapshot:   resp.GetFullSnapshot(),
		Entries:        make([]ports.DictionaryEntry, len(resp.GetEntries())),
	}
	for i, e := range resp.GetEntries() {
		out.Entries[i] = ports.DictionaryEntry{
			MerchantKey: e.GetMerchantKey(),
			CategoryID:  e.GetCategoryId(),
			Version:     e.GetVersion(),
			Deleted:     e.GetDeleted(),
		}
	}
	return out, nil
}

// InterpretLedgerQuery implements ports.AILedgerSearch. The query is scrubbed by
// the caller, and the AI service refuses one that still holds personal data; it is
// never stored or logged here.
func (a *AIClient) InterpretLedgerQuery(ctx context.Context, q ports.LedgerQuery) (*ports.LedgerInterpretation, error) {
	var resp *aiv1.InterpretLedgerQueryResponse
	err := a.breaker.Execute(ctx, func(ctx context.Context) error {
		ctx, cancel := context.WithTimeout(ctx, a.knTimeout)
		defer cancel()
		var err error
		resp, err = a.knowledge.InterpretLedgerQuery(ctx, &aiv1.InterpretLedgerQueryRequest{
			Query:           q.Text,
			Locale:          toProtoLocale(q.Locale),
			TodayJalali:     q.TodayJalali,
			TaxonomyVersion: int32(q.TaxonomyVersion),
			RequestId:       RequestIDFromContext(ctx),
		})
		return err
	})
	if err != nil {
		return nil, err
	}
	f := resp.GetFilter()
	out := &ports.LedgerInterpretation{
		CategoryIDs:        f.GetCategoryIds(),
		Merchants:          make([]ports.MerchantMatch, len(f.GetMerchants())),
		Direction:          f.GetDirection(),
		JalaliFrom:         f.GetJalaliFrom(),
		JalaliTo:           f.GetJalaliTo(),
		AmountMinMinor:     f.GetAmountMinMinor(),
		AmountMaxMinor:     f.GetAmountMaxMinor(),
		TextTerms:          f.GetTextTerms(),
		ExplanationFA:      resp.GetExplanationFa(),
		ConfidencePermille: permille(resp.GetConfidence()),
		ModelID:            resp.GetModelId(),
		PromptVersion:      resp.GetPromptVersion(),
	}
	for i, m := range f.GetMerchants() {
		out.Merchants[i] = ports.MerchantMatch{
			MerchantKey: m.GetMerchantKey(), Text: m.GetText(), CategoryID: m.GetCategoryId(), ScorePermille: permille(m.GetScore()),
		}
	}
	return out, nil
}

func toProtoItem(it ports.ClassifyItem) *aiv1.ClassifyItem {
	p := &aiv1.ClassifyItem{
		ItemId:          it.ItemID,
		MerchantText:    it.MerchantText,
		Direction:       toProtoDirection(it.Direction),
		BankId:          it.BankID,
		TransactionType: toProtoTxnType(it.TxnType),
		Channel:         aiv1.Channel_CHANNEL_UNSPECIFIED,
		Locale:          toProtoLocale(it.Locale),
	}
	bucket := int32(it.AmountBucket)
	p.AmountBucket = &bucket
	return p
}

func toProtoDirection(d string) aiv1.Direction {
	switch d {
	case "debit":
		return aiv1.Direction_DIRECTION_DEBIT
	case "credit":
		return aiv1.Direction_DIRECTION_CREDIT
	default:
		return aiv1.Direction_DIRECTION_UNSPECIFIED
	}
}

// toProtoTxnType maps the REST transaction types onto the proto enum. The proto
// has one TRANSFER value for both directions (the item carries the direction),
// and no refund value, so a refund is OTHER.
func toProtoTxnType(t string) aiv1.TransactionType {
	switch t {
	case "purchase":
		return aiv1.TransactionType_TRANSACTION_TYPE_PURCHASE
	case "transfer_in", "transfer_out":
		return aiv1.TransactionType_TRANSACTION_TYPE_TRANSFER
	case "atm":
		return aiv1.TransactionType_TRANSACTION_TYPE_ATM_WITHDRAWAL
	case "fee":
		return aiv1.TransactionType_TRANSACTION_TYPE_FEE
	case "salary":
		return aiv1.TransactionType_TRANSACTION_TYPE_SALARY
	case "refund", "other":
		return aiv1.TransactionType_TRANSACTION_TYPE_OTHER
	default:
		return aiv1.TransactionType_TRANSACTION_TYPE_UNSPECIFIED
	}
}

// toProtoLocale turns the REST locale ("fa" | "en") into a BCP 47 tag.
func toProtoLocale(l string) string {
	if l == "fa" {
		return "fa-IR"
	}
	return l
}

func fromProtoPrediction(p *aiv1.Prediction) ports.ClassifyPrediction {
	out := ports.ClassifyPrediction{
		ItemID:             p.GetItemId(),
		ConfidencePermille: permille(p.GetConfidence()),
		Level:              fromProtoLevel(p.GetLevel()),
		ModelID:            p.GetModelId(),
		PromptVersion:      p.GetPromptVersion(),
	}
	if id := p.GetCategoryId(); id != "" {
		out.CategoryID = &id
	}
	for _, alt := range p.GetAlternatives() {
		out.Alternatives = append(out.Alternatives, ports.ClassifyAlternative{
			CategoryID: alt.GetCategoryId(), ConfidencePermille: permille(alt.GetConfidence()),
		})
	}
	return out
}

func fromProtoLevel(l aiv1.Level) string {
	switch l {
	case aiv1.Level_LEVEL_CACHE:
		return "cache"
	case aiv1.Level_LEVEL_DICTIONARY:
		return "dictionary"
	case aiv1.Level_LEVEL_RETRIEVAL:
		return "retrieval"
	case aiv1.Level_LEVEL_LLM:
		return "llm"
	default:
		return "none"
	}
}

// permille converts a 0..1 score to 0..1000, clamped. Money never goes through
// here (INV-7); this is for model confidences only.
func permille(f float32) int {
	v := int(math.Round(float64(f) * 1000))
	return min(max(v, 0), 1000)
}

// SubmitSkeletons forwards anonymized SMS skeletons to TemplateInductionService.SubmitSkeletons
// under the shared AI circuit breaker and 5s timeout.
func (a *AIClient) SubmitSkeletons(ctx context.Context, skeletons []*aiv1.Skeleton) (*aiv1.SubmitSkeletonsResponse, error) {
	var resp *aiv1.SubmitSkeletonsResponse
	err := a.breaker.Execute(ctx, func(ctx context.Context) error {
		ctx, cancel := context.WithTimeout(ctx, a.knTimeout)
		defer cancel()
		var err error
		resp, err = a.induction.SubmitSkeletons(ctx, &aiv1.SubmitSkeletonsRequest{
			Skeletons: skeletons,
		})
		return err
	})
	if err != nil {
		return nil, err
	}
	return resp, nil
}
