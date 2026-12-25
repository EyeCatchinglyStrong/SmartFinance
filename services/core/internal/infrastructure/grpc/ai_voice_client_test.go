package grpc

import (
	"context"
	"net"
	"testing"
	"time"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
	"google.golang.org/grpc/test/bufconn"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/timestamppb"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

type fakeVoice struct {
	aiv1.UnimplementedVoiceLabelServiceServer
	req      *aiv1.ResolveVoiceLabelRequest
	deadline time.Time
	hasDL    bool
	resp     *aiv1.ResolveVoiceLabelResponse
	err      error
	calls    int
}

func (f *fakeVoice) ResolveVoiceLabel(ctx context.Context, in *aiv1.ResolveVoiceLabelRequest) (*aiv1.ResolveVoiceLabelResponse, error) {
	f.calls++
	f.req = in
	f.deadline, f.hasDL = ctx.Deadline()
	if f.err != nil {
		return nil, f.err
	}
	return f.resp, nil
}

func startVoiceAI(t *testing.T, vc *fakeVoice, opts AIClientOptions) *AIClient {
	t.Helper()
	return startVoiceAndClassifier(t, vc, &fakeClassifier{}, opts)
}

func startVoiceAndClassifier(t *testing.T, vc *fakeVoice, cls *fakeClassifier, opts AIClientOptions) *AIClient {
	t.Helper()
	lis := bufconn.Listen(1 << 20)
	srv := grpc.NewServer()
	aiv1.RegisterVoiceLabelServiceServer(srv, vc)
	aiv1.RegisterClassifierServiceServer(srv, cls)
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

func voiceRequest() ports.VoiceLabelRequest {
	occurred := time.Date(2026, 12, 1, 9, 30, 0, 0, time.UTC)
	return ports.VoiceLabelRequest{
		Transcript: "صد و بیست تومن اسنپ",
		Candidates: []ports.VoiceCandidate{
			{
				RowID:           "row-1",
				AmountMinor:     1_235_000,
				Currency:        "IRR",
				Direction:       "debit",
				OccurredAt:      occurred,
				MerchantDisplay: "اسنپ",
				LabelSource:     ports.VoiceLabelSourceNone,
				Note:            "سفر درون‌شهری",
			},
			{
				RowID:       "row-2",
				AmountMinor: 9_000_000,
				Currency:    "IRR",
				Direction:   "credit",
				OccurredAt:  occurred,
				LabelSource: ports.VoiceLabelSourceUser,
				CategoryID:  "income.salary",
			},
		},
		TaxonomyVersion: 3,
		RequestID:       "req-7",
		Now:             time.Date(2026, 12, 9, 3, 0, 0, 0, time.UTC),
	}
}

func TestResolveVoiceLabelMapsRequestAndResponse(t *testing.T) {
	vc := &fakeVoice{resp: &aiv1.ResolveVoiceLabelResponse{
		Transcript: "صد و بیست تومن اسنپ",
		Outcome:    aiv1.VoiceOutcome_VOICE_OUTCOME_MATCHED,
		Proposals: []*aiv1.VoiceLabelProposal{{
			RowId:             "row-1",
			MerchantKey:       "snapp",
			MerchantDisplayFa: "اسنپ",
			CategoryId:        "transport.ride_hailing",
			Confidence:        0.83,
			ReplacesUserLabel: false,
			ReasonFa:          "مبلغ و نام فروشنده با این ردیف می‌خواند.",
		}},
		SpokenAmountMinor:  proto.Int64(1_200_000),
		SpokenMerchantText: "اسنپ",
		Level:              aiv1.Level_LEVEL_LLM,
		SttModelId:         "groq.whisper-large-v3",
		ModelId:            "gpt-4o-mini",
		PromptVersion:      "voice_label@1.2.0",
	}}
	client := startVoiceAI(t, vc, AIClientOptions{})

	got, err := client.ResolveVoiceLabel(context.Background(), voiceRequest())
	if err != nil {
		t.Fatalf("ResolveVoiceLabel: %v", err)
	}

	// Request mapping.
	if vc.req.GetTranscript() != "صد و بیست تومن اسنپ" {
		t.Errorf("transcript = %q", vc.req.GetTranscript())
	}
	if vc.req.GetAudio() != nil {
		t.Error("audio set on a transcript request")
	}
	if vc.req.GetTaxonomyVersion() != 3 || vc.req.GetRequestId() != "req-7" {
		t.Errorf("taxonomy/request id = %d/%q", vc.req.GetTaxonomyVersion(), vc.req.GetRequestId())
	}
	if n := len(vc.req.GetCandidates()); n != 2 {
		t.Fatalf("candidates = %d, want 2", n)
	}
	first := vc.req.GetCandidates()[0]
	if first.GetAmountMinor() != 1_235_000 || first.GetCurrency() != "IRR" {
		t.Errorf("candidate money = %d %s", first.GetAmountMinor(), first.GetCurrency())
	}
	if first.GetDirection() != aiv1.Direction_DIRECTION_DEBIT {
		t.Errorf("direction = %v", first.GetDirection())
	}
	if first.GetLabelSource() != aiv1.LabelSource_LABEL_SOURCE_NONE {
		t.Errorf("label source = %v", first.GetLabelSource())
	}
	if first.GetNote() != "سفر درون‌شهری" {
		t.Errorf("note = %q", first.GetNote())
	}
	if !first.GetOccurredAt().AsTime().Equal(time.Date(2026, 12, 1, 9, 30, 0, 0, time.UTC)) {
		t.Errorf("occurred_at = %v", first.GetOccurredAt().AsTime())
	}
	if vc.req.GetCandidates()[1].GetLabelSource() != aiv1.LabelSource_LABEL_SOURCE_USER {
		t.Error("second candidate should carry the user label source")
	}

	// Response mapping.
	if got.Outcome != ports.VoiceOutcomeMatched {
		t.Errorf("outcome = %q", got.Outcome)
	}
	if len(got.Proposals) != 1 {
		t.Fatalf("proposals = %d, want 1", len(got.Proposals))
	}
	p := got.Proposals[0]
	if p.RowID != "row-1" || p.CategoryID != "transport.ride_hailing" || p.MerchantKey != "snapp" {
		t.Errorf("proposal = %+v", p)
	}
	if p.ConfidencePermille != 830 {
		t.Errorf("confidence = %d permille, want 830", p.ConfidencePermille)
	}
	if p.MerchantDisplayFA != "اسنپ" || p.ReplacesUserLabel {
		t.Errorf("display/replaces = %q/%v", p.MerchantDisplayFA, p.ReplacesUserLabel)
	}
	if got.SpokenAmountMinor == nil || *got.SpokenAmountMinor != 1_200_000 {
		t.Errorf("spoken amount = %v, want 1200000", got.SpokenAmountMinor)
	}
	if got.SpokenMerchantText != "اسنپ" {
		t.Errorf("spoken merchant = %q", got.SpokenMerchantText)
	}
	if got.Level != "llm" || got.ModelID != "gpt-4o-mini" ||
		got.PromptVersion != "voice_label@1.2.0" || got.STTModelID != "groq.whisper-large-v3" {
		t.Errorf("provenance incomplete: %+v", got)
	}
}

func TestResolveVoiceLabelSendsAudioAndLocale(t *testing.T) {
	vc := &fakeVoice{resp: &aiv1.ResolveVoiceLabelResponse{Outcome: aiv1.VoiceOutcome_VOICE_OUTCOME_NOT_FOUND}}
	client := startVoiceAI(t, vc, AIClientOptions{})

	req := voiceRequest()
	req.Transcript = ""
	req.Audio = &ports.VoiceAudio{Bytes: []byte{0x1, 0x2, 0x3}, MimeType: "audio/m4a"}
	if _, err := client.ResolveVoiceLabel(context.Background(), req); err != nil {
		t.Fatalf("ResolveVoiceLabel: %v", err)
	}

	audio := vc.req.GetAudio()
	if audio == nil {
		t.Fatal("audio not sent")
	}
	if len(audio.GetContent()) != 3 || audio.GetMimeType() != "audio/m4a" {
		t.Errorf("audio = %d bytes, %q", len(audio.GetContent()), audio.GetMimeType())
	}
	if audio.GetLocale() != "fa-IR" {
		t.Errorf("locale = %q, want fa-IR", audio.GetLocale())
	}
	if vc.req.GetTranscript() != "" {
		t.Error("transcript set on an audio request")
	}
}

func TestResolveVoiceLabelAppliesItsOwnDeadline(t *testing.T) {
	vc := &fakeVoice{resp: &aiv1.ResolveVoiceLabelResponse{}}
	client := startVoiceAI(t, vc, AIClientOptions{})

	start := time.Now()
	if _, err := client.ResolveVoiceLabel(context.Background(), voiceRequest()); err != nil {
		t.Fatalf("ResolveVoiceLabel: %v", err)
	}
	if !vc.hasDL {
		t.Fatal("no deadline reached the server")
	}
	// The voice deadline is far longer than the classify one: transcription plus
	// an LLM hop. Assert the budget it was given, not the wall clock.
	if budget := vc.deadline.Sub(start); budget < 20*time.Second || budget > VoiceTimeout+time.Second {
		t.Errorf("deadline budget = %v, want about %v", budget, VoiceTimeout)
	}
}

func TestResolveVoiceLabelUnknownOutcomeReadsAsNotUnderstood(t *testing.T) {
	vc := &fakeVoice{resp: &aiv1.ResolveVoiceLabelResponse{
		Outcome: aiv1.VoiceOutcome_VOICE_OUTCOME_UNSPECIFIED,
	}}
	client := startVoiceAI(t, vc, AIClientOptions{})

	got, err := client.ResolveVoiceLabel(context.Background(), voiceRequest())
	if err != nil {
		t.Fatalf("ResolveVoiceLabel: %v", err)
	}
	if got.Outcome != ports.VoiceOutcomeNotUnderstood {
		t.Errorf("outcome = %q, want not_understood", got.Outcome)
	}
	if len(got.Proposals) != 0 {
		t.Error("an unreadable outcome must not carry proposals")
	}
	if got.SpokenAmountMinor != nil {
		t.Errorf("spoken amount = %v, want nil when none was sent", *got.SpokenAmountMinor)
	}
}

func TestResolveVoiceLabelOutageOpensItsOwnBreaker(t *testing.T) {
	vc := &fakeVoice{err: status.Error(codes.Unavailable, "ai down")}
	client := startVoiceAI(t, vc, AIClientOptions{MaxConsecutiveFailures: 2})

	for range 2 {
		if _, err := client.ResolveVoiceLabel(context.Background(), voiceRequest()); err == nil {
			t.Fatal("expected the call to fail")
		}
	}
	if client.VoiceBreakerState() != StateOpen {
		t.Fatalf("voice breaker = %v, want open", client.VoiceBreakerState())
	}
	// Open breaker: the next call must not reach the service at all.
	before := vc.calls
	if _, err := client.ResolveVoiceLabel(context.Background(), voiceRequest()); err == nil {
		t.Fatal("expected the open breaker to refuse the call")
	}
	if vc.calls != before {
		t.Errorf("call reached the service through an open breaker (%d -> %d)", before, vc.calls)
	}
}

func TestResolveVoiceLabelValidationErrorsDoNotOpenTheBreaker(t *testing.T) {
	vc := &fakeVoice{err: status.Error(codes.FailedPrecondition, "taxonomy mismatch")}
	client := startVoiceAI(t, vc, AIClientOptions{MaxConsecutiveFailures: 2})

	for range 3 {
		if _, err := client.ResolveVoiceLabel(context.Background(), voiceRequest()); err == nil {
			t.Fatal("expected the call to fail")
		}
	}
	if client.VoiceBreakerState() == StateOpen {
		t.Error("a request-shaped error must not open the breaker")
	}
}

// The AI service answers Unavailable for voice when no speech provider is
// configured or the provider is down, while it still classifies normally.
func TestVoiceOutageDoesNotStopClassification(t *testing.T) {
	vc := &fakeVoice{err: status.Error(codes.Unavailable, "voice labelling is not configured")}
	cls := &fakeClassifier{resp: &aiv1.ClassifyResponse{Predictions: []*aiv1.Prediction{{}}}}
	var changes int
	client := startVoiceAndClassifier(t, vc, cls, AIClientOptions{
		MaxConsecutiveFailures: 2,
		OnStateChange:          func(string, State, State) { changes++ },
	})

	for range 3 {
		if _, err := client.ResolveVoiceLabel(context.Background(), voiceRequest()); err == nil {
			t.Fatal("expected the voice call to fail")
		}
	}

	if _, err := client.Classify(context.Background(), 1, []ports.ClassifyItem{{}}); err != nil {
		t.Fatalf("Classify after a voice outage: %v", err)
	}
	if cls.calls != 1 {
		t.Errorf("classifier calls = %d, want 1", cls.calls)
	}
	if client.BreakerState() != StateClosed || changes != 0 {
		t.Errorf("classification breaker = %v after %d changes, want closed and untouched", client.BreakerState(), changes)
	}
}

func TestResolveVoiceLabelOmitsUnsetTimestamps(t *testing.T) {
	vc := &fakeVoice{resp: &aiv1.ResolveVoiceLabelResponse{}}
	client := startVoiceAI(t, vc, AIClientOptions{})

	req := voiceRequest()
	req.Now = time.Time{}
	req.Candidates[0].OccurredAt = time.Time{}
	if _, err := client.ResolveVoiceLabel(context.Background(), req); err != nil {
		t.Fatalf("ResolveVoiceLabel: %v", err)
	}
	// A zero time must travel as an absent field, not as year 1: the AI service
	// reads an absent now as "use the server clock".
	if vc.req.GetNow() != nil {
		t.Errorf("now = %v, want absent", vc.req.GetNow())
	}
	if vc.req.GetCandidates()[0].GetOccurredAt() != nil {
		t.Error("occurred_at should be absent when unset")
	}
	var _ *timestamppb.Timestamp = vc.req.GetNow()
}
