package grpc

import (
	"context"
	"errors"
	"net"
	"reflect"
	"testing"
	"time"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/metadata"
	"google.golang.org/grpc/status"
	"google.golang.org/grpc/test/bufconn"
	"google.golang.org/protobuf/proto"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

type fakeClassifier struct {
	aiv1.UnimplementedClassifierServiceServer
	req      *aiv1.ClassifyRequest
	md       metadata.MD
	deadline time.Time
	hasDL    bool
	resp     *aiv1.ClassifyResponse
	err      error
	calls    int
}

func (f *fakeClassifier) Classify(ctx context.Context, in *aiv1.ClassifyRequest) (*aiv1.ClassifyResponse, error) {
	f.calls++
	f.req = in
	f.md, _ = metadata.FromIncomingContext(ctx)
	f.deadline, f.hasDL = ctx.Deadline()
	if f.err != nil {
		return nil, f.err
	}
	return f.resp, nil
}

type fakeKnowledge struct {
	aiv1.UnimplementedKnowledgeServiceServer
	deltaReq *aiv1.GetDictionaryDeltaRequest
	queryReq *aiv1.InterpretLedgerQueryRequest
	deadline time.Time
	delta    *aiv1.GetDictionaryDeltaResponse
	answer   *aiv1.InterpretLedgerQueryResponse
	err      error
}

func (f *fakeKnowledge) GetDictionaryDelta(ctx context.Context, in *aiv1.GetDictionaryDeltaRequest) (*aiv1.GetDictionaryDeltaResponse, error) {
	f.deltaReq = in
	f.deadline, _ = ctx.Deadline()
	if f.err != nil {
		return nil, f.err
	}
	return f.delta, nil
}

func (f *fakeKnowledge) InterpretLedgerQuery(ctx context.Context, in *aiv1.InterpretLedgerQueryRequest) (*aiv1.InterpretLedgerQueryResponse, error) {
	f.queryReq = in
	f.deadline, _ = ctx.Deadline()
	if f.err != nil {
		return nil, f.err
	}
	return f.answer, nil
}

type fakeInduction struct {
	aiv1.UnimplementedTemplateInductionServiceServer
	req      *aiv1.SubmitSkeletonsRequest
	deadline time.Time
	hasDL    bool
	resp     *aiv1.SubmitSkeletonsResponse
	err      error
	calls    int
}

func (f *fakeInduction) SubmitSkeletons(ctx context.Context, in *aiv1.SubmitSkeletonsRequest) (*aiv1.SubmitSkeletonsResponse, error) {
	f.calls++
	f.req = in
	f.deadline, f.hasDL = ctx.Deadline()
	if f.err != nil {
		return nil, f.err
	}
	return f.resp, nil
}

func startAIWithInduction(t *testing.T, cls *fakeClassifier, kn *fakeKnowledge, ind *fakeInduction, opts AIClientOptions) *AIClient {
	t.Helper()
	lis := bufconn.Listen(1 << 20)
	srv := grpc.NewServer()
	aiv1.RegisterClassifierServiceServer(srv, cls)
	aiv1.RegisterKnowledgeServiceServer(srv, kn)
	if ind != nil {
		aiv1.RegisterTemplateInductionServiceServer(srv, ind)
	}
	go func() { _ = srv.Serve(lis) }()
	t.Cleanup(srv.Stop)
	c, err := Dial(Config{
		Target:           "passthrough:///bufnet",
		ExtraDialOptions: []grpc.DialOption{grpc.WithContextDialer(func(context.Context, string) (net.Conn, error) { return lis.Dial() })},
	})
	if err != nil {
		t.Fatalf("Dial: %v", err)
	}
	t.Cleanup(func() { _ = c.Close() })
	return NewAIClient(c, opts)
}

func startAI(t *testing.T, cls *fakeClassifier, kn *fakeKnowledge, opts AIClientOptions) *AIClient {
	return startAIWithInduction(t, cls, kn, nil, opts)
}

func sampleItems() []ports.ClassifyItem {
	return []ports.ClassifyItem{
		{ItemID: "a", MerchantText: "snapp", MerchantKey: "snapp", Direction: "debit", AmountBucket: 5, BankID: "bank-melli", TxnType: "purchase", Locale: "fa"},
		{ItemID: "b", MerchantText: "salary", MerchantKey: "salary", Direction: "credit", AmountBucket: 8, TxnType: "transfer_in", Locale: "en"},
	}
}

func TestClassifyMapsRequestAndResponse(t *testing.T) {
	cls := &fakeClassifier{resp: &aiv1.ClassifyResponse{Predictions: []*aiv1.Prediction{
		{ItemId: "a", CategoryId: "transport.taxi", Confidence: 0.9234, Level: aiv1.Level_LEVEL_LLM, ModelId: "m1", PromptVersion: "p3",
			Alternatives: []*aiv1.Alternative{{CategoryId: "food.dining", Confidence: 0.05}}},
		{ItemId: "b", Level: aiv1.Level_LEVEL_NONE},
	}}}
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{})

	ctx := WithRequestID(context.Background(), "req-1")
	got, err := c.Classify(ctx, 7, sampleItems())
	if err != nil {
		t.Fatalf("Classify: %v", err)
	}

	if cls.req.GetTaxonomyVersion() != 7 || cls.req.GetRequestId() != "req-1" || len(cls.req.GetItems()) != 2 {
		t.Fatalf("request = %v", cls.req)
	}
	a := cls.req.GetItems()[0]
	if a.GetDirection() != aiv1.Direction_DIRECTION_DEBIT || a.GetTransactionType() != aiv1.TransactionType_TRANSACTION_TYPE_PURCHASE ||
		a.GetAmountBucket() != 5 || a.GetLocale() != "fa-IR" || a.GetBankId() != "bank-melli" {
		t.Errorf("item a = %v", a)
	}
	b := cls.req.GetItems()[1]
	if b.GetDirection() != aiv1.Direction_DIRECTION_CREDIT || b.GetTransactionType() != aiv1.TransactionType_TRANSACTION_TYPE_TRANSFER || b.GetLocale() != "en" {
		t.Errorf("item b = %v", b)
	}

	if len(got) != 2 {
		t.Fatalf("got %d predictions", len(got))
	}
	if got[0].CategoryID == nil || *got[0].CategoryID != "transport.taxi" || got[0].ConfidencePermille != 923 ||
		got[0].Level != "llm" || got[0].ModelID != "m1" || got[0].PromptVersion != "p3" {
		t.Errorf("prediction 0 = %+v", got[0])
	}
	if len(got[0].Alternatives) != 1 || got[0].Alternatives[0].CategoryID != "food.dining" || got[0].Alternatives[0].ConfidencePermille != 50 {
		t.Errorf("alternatives = %+v", got[0].Alternatives)
	}
	if got[1].CategoryID != nil || got[1].Level != "none" {
		t.Errorf("prediction 1 = %+v, want nil category and level none", got[1])
	}
}

func TestClassifyAppliesEightSecondDeadlineAndMetadata(t *testing.T) {
	cls := &fakeClassifier{resp: &aiv1.ClassifyResponse{Predictions: []*aiv1.Prediction{{ItemId: "a"}, {ItemId: "b"}}}}
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{})

	start := time.Now()
	if _, err := c.Classify(WithRequestID(ctxWithTrace(t), "req-2"), 1, sampleItems()); err != nil {
		t.Fatalf("Classify: %v", err)
	}
	if !cls.hasDL {
		t.Fatal("no deadline on the server side")
	}
	if d := cls.deadline.Sub(start); d < 7*time.Second || d > 8*time.Second+500*time.Millisecond {
		t.Errorf("deadline in %v, want about 8s", d)
	}
	if got := cls.md.Get(MetadataRequestID); len(got) != 1 || got[0] != "req-2" {
		t.Errorf("x-request-id = %v", got)
	}
	if got := cls.md.Get("traceparent"); len(got) != 1 || got[0] != testTraceparent {
		t.Errorf("traceparent = %v", got)
	}
}

func TestClassifyRejectsMismatchedPredictionCount(t *testing.T) {
	cls := &fakeClassifier{resp: &aiv1.ClassifyResponse{Predictions: []*aiv1.Prediction{{ItemId: "a"}}}}
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{})
	if _, err := c.Classify(context.Background(), 1, sampleItems()); err == nil {
		t.Fatal("want an error when the service returns fewer predictions than items")
	}
}

func TestClassifyOpensBreakerAfterFiveFailures(t *testing.T) {
	cls := &fakeClassifier{err: status.Error(codes.Unavailable, "down")}
	var states []State
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{OnStateChange: func(_ string, _, to State) { states = append(states, to) }})

	for i := 0; i < DefaultMaxConsecutiveFailures; i++ {
		if _, err := c.Classify(context.Background(), 1, sampleItems()); err == nil {
			t.Fatalf("call %d: want error", i)
		}
	}
	if cls.calls != DefaultMaxConsecutiveFailures {
		t.Fatalf("server calls = %d", cls.calls)
	}
	_, err := c.Classify(context.Background(), 1, sampleItems())
	if !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("err = %v, want ErrCircuitOpen", err)
	}
	if cls.calls != DefaultMaxConsecutiveFailures {
		t.Errorf("open breaker still called the service (%d calls)", cls.calls)
	}
	if c.BreakerState() != StateOpen || len(states) != 1 || states[0] != StateOpen {
		t.Errorf("state = %v, transitions = %v", c.BreakerState(), states)
	}
}

func TestClassifyApplicationErrorsDoNotOpenBreaker(t *testing.T) {
	cls := &fakeClassifier{err: status.Error(codes.InvalidArgument, "bad")}
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{})
	for i := 0; i < DefaultMaxConsecutiveFailures+2; i++ {
		_, _ = c.Classify(context.Background(), 1, sampleItems())
	}
	if c.BreakerState() != StateClosed {
		t.Errorf("state = %v, want closed: InvalidArgument is the caller's fault, not an outage", c.BreakerState())
	}
}

func TestDictionaryDeltaMapsAndUsesFiveSecondDeadline(t *testing.T) {
	kn := &fakeKnowledge{delta: &aiv1.GetDictionaryDeltaResponse{
		CurrentVersion: 9, FullSnapshot: true,
		Entries: []*aiv1.DictionaryEntry{{MerchantKey: "snapp", CategoryId: "transport.taxi", Version: 8}, {MerchantKey: "old", Version: 9, Deleted: true}},
	}}
	c := startAI(t, &fakeClassifier{}, kn, AIClientOptions{})

	start := time.Now()
	got, err := c.DictionaryDelta(context.Background(), 3, 1)
	if err != nil {
		t.Fatalf("DictionaryDelta: %v", err)
	}
	if kn.deltaReq.GetSinceVersion() != 3 || kn.deltaReq.GetTaxonomyVersion() != 1 {
		t.Errorf("request = %v", kn.deltaReq)
	}
	if d := kn.deadline.Sub(start); d < 4*time.Second || d > 5*time.Second+500*time.Millisecond {
		t.Errorf("deadline in %v, want about 5s", d)
	}
	if got.CurrentVersion != 9 || !got.FullSnapshot || len(got.Entries) != 2 || got.Entries[0].MerchantKey != "snapp" || !got.Entries[1].Deleted {
		t.Errorf("delta = %+v", got)
	}
}

func TestInterpretLedgerQueryMapsBothWays(t *testing.T) {
	kn := &fakeKnowledge{answer: &aiv1.InterpretLedgerQueryResponse{
		Filter: &aiv1.LedgerFilter{
			CategoryIds:    []string{"food.cafe"},
			Merchants:      []*aiv1.MerchantMatch{{MerchantKey: "snapp", Text: "اسنپ", CategoryId: "transport.ride_hailing", Score: 1}},
			Direction:      "debit",
			JalaliFrom:     "1405-07-01",
			JalaliTo:       "1405-07-30",
			AmountMinMinor: 2_000_000,
			AmountMaxMinor: 9_007_199_254_740_993, // a double cannot hold it
			TextTerms:      []string{"شیدا"},
		},
		ExplanationFa: "کافه و کافی‌شاپ",
		Confidence:    0.95,
		ModelId:       "rules",
		PromptVersion: "search@1.0.0",
	}}
	c := startAI(t, &fakeClassifier{}, kn, AIClientOptions{})

	start := time.Now()
	got, err := c.InterpretLedgerQuery(WithRequestID(context.Background(), "req-3"), ports.LedgerQuery{
		Text: "قهوه ماه پیش", Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 1,
	})
	if err != nil {
		t.Fatalf("InterpretLedgerQuery: %v", err)
	}
	wantReq := &aiv1.InterpretLedgerQueryRequest{
		Query: "قهوه ماه پیش", Locale: "fa-IR", TodayJalali: "1405-08-15", TaxonomyVersion: 1, RequestId: "req-3",
	}
	if !proto.Equal(kn.queryReq, wantReq) {
		t.Errorf("request = %v, want %v", kn.queryReq, wantReq)
	}
	if left := kn.deadline.Sub(start); left < 4*time.Second || left > 6*time.Second {
		t.Errorf("deadline in %v, want about 5 s", left)
	}
	want := &ports.LedgerInterpretation{
		CategoryIDs:        []string{"food.cafe"},
		Merchants:          []ports.MerchantMatch{{MerchantKey: "snapp", Text: "اسنپ", CategoryID: "transport.ride_hailing", ScorePermille: 1000}},
		Direction:          "debit",
		JalaliFrom:         "1405-07-01",
		JalaliTo:           "1405-07-30",
		AmountMinMinor:     2_000_000,
		AmountMaxMinor:     9_007_199_254_740_993,
		TextTerms:          []string{"شیدا"},
		ExplanationFA:      "کافه و کافی‌شاپ",
		ConfidencePermille: 950,
		ModelID:            "rules",
		PromptVersion:      "search@1.0.0",
	}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("got  %+v\nwant %+v", got, want)
	}
}

func TestKnowledgeCallsShareTheBreaker(t *testing.T) {
	kn := &fakeKnowledge{err: status.Error(codes.Unavailable, "down")}
	c := startAI(t, &fakeClassifier{}, kn, AIClientOptions{})
	for i := 0; i < DefaultMaxConsecutiveFailures; i++ {
		_, _ = c.DictionaryDelta(context.Background(), 0, 1)
	}
	if _, err := c.InterpretLedgerQuery(context.Background(), ports.LedgerQuery{Text: "x"}); !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("err = %v, want ErrCircuitOpen after 5 knowledge failures", err)
	}
}

func TestSubmitSkeletonsForwardsAndSharesBreaker(t *testing.T) {
	ind := &fakeInduction{
		resp: &aiv1.SubmitSkeletonsResponse{Accepted: 1, RejectedPii: 0, Duplicates: 0},
	}
	c := startAIWithInduction(t, &fakeClassifier{}, &fakeKnowledge{}, ind, AIClientOptions{})

	start := time.Now()
	resp, err := c.SubmitSkeletons(context.Background(), []*aiv1.Skeleton{
		{
			BankId:          "bank-mellat",
			SenderId:        "9830001",
			SkeletonText:    "خرید {amount} ریال",
			ContributorHmac: []byte("hmac-bytes"),
			BundleVersion:   3,
			SkeletonHash:    "abc123",
		},
	})
	if err != nil {
		t.Fatalf("SubmitSkeletons: %v", err)
	}
	if resp.GetAccepted() != 1 || len(ind.req.GetSkeletons()) != 1 || ind.req.GetSkeletons()[0].GetBankId() != "bank-mellat" {
		t.Fatalf("unexpected response or request: resp=%v req=%v", resp, ind.req)
	}
	if !ind.hasDL || ind.deadline.Sub(start) < 4*time.Second || ind.deadline.Sub(start) > 6*time.Second {
		t.Fatalf("expected ~5s deadline, got %v (hasDL=%v)", ind.deadline.Sub(start), ind.hasDL)
	}

	ind.err = status.Error(codes.Unavailable, "down")
	for i := 0; i < DefaultMaxConsecutiveFailures; i++ {
		_, _ = c.SubmitSkeletons(context.Background(), []*aiv1.Skeleton{{BankId: "bank-mellat"}})
	}
	if _, err := c.SubmitSkeletons(context.Background(), []*aiv1.Skeleton{{BankId: "bank-mellat"}}); !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("err = %v, want ErrCircuitOpen", err)
	}
}

func TestClassifyHonoursConfiguredTimeout(t *testing.T) {
	cls := &fakeClassifier{resp: &aiv1.ClassifyResponse{Predictions: []*aiv1.Prediction{{ItemId: "a"}, {ItemId: "b"}}}}
	c := startAI(t, cls, &fakeKnowledge{}, AIClientOptions{ClassifyTimeout: 2 * time.Second})

	start := time.Now()
	if _, err := c.Classify(WithRequestID(ctxWithTrace(t), "req-3"), 1, sampleItems()); err != nil {
		t.Fatalf("Classify: %v", err)
	}
	if d := cls.deadline.Sub(start); d < time.Second || d > 2*time.Second+500*time.Millisecond {
		t.Errorf("deadline in %v, want about 2s", d)
	}
}
