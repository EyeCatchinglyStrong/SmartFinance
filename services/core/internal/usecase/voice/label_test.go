package voice_test

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/voice"
)

type fakeVoiceAI struct {
	got  ports.VoiceLabelRequest
	res  *ports.VoiceLabelResult
	err  error
	call int
}

func (f *fakeVoiceAI) ResolveVoiceLabel(_ context.Context, req ports.VoiceLabelRequest) (*ports.VoiceLabelResult, error) {
	f.call++
	f.got = req
	return f.res, f.err
}

type fakeScrubber struct{}

func (fakeScrubber) Scrub(s string) string {
	if s == "" {
		return s
	}
	return "scrubbed:" + s
}

type fakeTax struct{ v int }

func (f fakeTax) LatestVersion(context.Context) (int, error) { return f.v, nil }

func amount(v int64) *int64 { return &v }

func matched() *ports.VoiceLabelResult {
	return &ports.VoiceLabelResult{
		Outcome:    ports.VoiceOutcomeMatched,
		Transcript: "صد و بیست اسنپ",
		Proposals: []ports.VoiceProposal{{
			RowID:              "row-1",
			CategoryID:         "transport.ride_hailing",
			MerchantKey:        "snapp",
			MerchantDisplayFA:  "اسنپ",
			ConfidencePermille: 930,
			ReasonFA:           "نزدیک‌ترین تراکنش بدون برچسب",
		}},
		SpokenAmountMinor:  amount(1_200_000),
		SpokenMerchantText: "اسنپ",
		Level:              "llm",
		ModelID:            "gpt-4o-mini",
		PromptVersion:      "voice_label@1.2.0",
		STTModelID:         "groq.whisper-large-v3",
	}
}

func request() voice.LabelRequest {
	return voice.LabelRequest{
		Transcript:      "صد و بیست اسنپ",
		Locale:          "fa",
		TaxonomyVersion: 3,
		Candidates: []voice.Candidate{{
			RowID:           "row-1",
			AmountMinor:     "1235000",
			Currency:        "irr",
			Direction:       "debit",
			OccurredAt:      "2026-12-06T10:15:00Z",
			MerchantDisplay: "اسنپ",
			Note:            "سفر درون‌شهری",
			LabelSource:     "none",
		}},
	}
}

func newUseCase(ai ports.AIVoiceLabel) *voice.LabelUseCase {
	return voice.NewLabelUseCase(ai, fakeScrubber{}, fakeTax{v: 3}, nil)
}

func TestExecuteMapsRequestAndResponse(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	got, err := newUseCase(ai).Execute(context.Background(), request(), nil, "req-9")
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}

	if ai.got.RequestID != "req-9" || ai.got.TaxonomyVersion != 3 {
		t.Errorf("request id/taxonomy = %q/%d", ai.got.RequestID, ai.got.TaxonomyVersion)
	}
	if len(ai.got.Candidates) != 1 {
		t.Fatalf("candidates = %d", len(ai.got.Candidates))
	}
	c := ai.got.Candidates[0]
	// Money is parsed out of its decimal string and stays int64 (INV-7).
	if c.AmountMinor != 1_235_000 {
		t.Errorf("amount = %d", c.AmountMinor)
	}
	if c.Currency != "IRR" {
		t.Errorf("currency = %q, want it upper-cased", c.Currency)
	}
	if !c.OccurredAt.Equal(time.Date(2026, 12, 6, 10, 15, 0, 0, time.UTC)) {
		t.Errorf("occurred_at = %v", c.OccurredAt)
	}
	if c.LabelSource != ports.VoiceLabelSourceNone {
		t.Errorf("label source = %q", c.LabelSource)
	}

	if got.Outcome != "matched" || got.Transcript != "صد و بیست اسنپ" {
		t.Errorf("outcome/transcript = %q/%q", got.Outcome, got.Transcript)
	}
	if len(got.Proposals) != 1 {
		t.Fatalf("proposals = %d", len(got.Proposals))
	}
	// Permille in, 0..1 out, as the contract declares confidence.
	if got.Proposals[0].Confidence != 0.93 {
		t.Errorf("confidence = %v, want 0.93", got.Proposals[0].Confidence)
	}
	if got.SpokenAmountMinor != "1200000" {
		t.Errorf("spoken amount = %q, want a decimal string", got.SpokenAmountMinor)
	}
	if got.Level != "llm" || got.ModelID != "gpt-4o-mini" ||
		got.PromptVersion != "voice_label@1.2.0" || got.STTModelID != "groq.whisper-large-v3" {
		t.Errorf("provenance incomplete: %+v", got)
	}
}

func TestExecuteScrubsEverythingThatLeaves(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	if _, err := newUseCase(ai).Execute(context.Background(), request(), nil, "r"); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	// INV-2: the transcript, the merchant and the note are all free text, and
	// this is the last hop before they leave the process.
	if !strings.HasPrefix(ai.got.Transcript, "scrubbed:") {
		t.Errorf("transcript not scrubbed: %q", ai.got.Transcript)
	}
	c := ai.got.Candidates[0]
	if !strings.HasPrefix(c.MerchantDisplay, "scrubbed:") {
		t.Errorf("merchant not scrubbed: %q", c.MerchantDisplay)
	}
	if !strings.HasPrefix(c.Note, "scrubbed:") {
		t.Errorf("note not scrubbed: %q", c.Note)
	}
}

func TestExecuteEmptyFieldsAreNotScrubbedIntoValues(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	req := request()
	req.Candidates[0].MerchantDisplay = ""
	req.Candidates[0].Note = ""
	if _, err := newUseCase(ai).Execute(context.Background(), req, nil, "r"); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	c := ai.got.Candidates[0]
	if c.MerchantDisplay != "" || c.Note != "" {
		t.Errorf("empty text became %q/%q", c.MerchantDisplay, c.Note)
	}
}

func TestExecuteAudioWinsOverTranscript(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	audio := &voice.Audio{Bytes: []byte{1, 2, 3}, MimeType: "audio/m4a"}
	if _, err := newUseCase(ai).Execute(context.Background(), request(), audio, "r"); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if ai.got.Audio == nil {
		t.Fatal("audio not forwarded")
	}
	if ai.got.Transcript != "" {
		t.Errorf("transcript = %q, want it dropped when audio is present", ai.got.Transcript)
	}
}

func TestExecuteAcceptsAudioWithoutTranscript(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	req := request()
	req.Transcript = ""
	audio := &voice.Audio{Bytes: []byte{1}, MimeType: "audio/webm"}
	if _, err := newUseCase(ai).Execute(context.Background(), req, audio, "r"); err != nil {
		t.Fatalf("Execute: %v", err)
	}
}

func TestExecuteRejectsNeitherAudioNorTranscript(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	req := request()
	req.Transcript = "   "
	_, err := newUseCase(ai).Execute(context.Background(), req, nil, "r")
	assertValidation(t, err, "transcript")
	if ai.call != 0 {
		t.Error("an invalid request reached the AI service")
	}
}

func TestExecuteRejectsOversizedAudio(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	audio := &voice.Audio{Bytes: make([]byte, voice.MaxAudioBytes+1), MimeType: "audio/m4a"}
	_, err := newUseCase(ai).Execute(context.Background(), request(), audio, "r")
	if !errors.Is(err, voice.ErrAudioTooLarge) {
		t.Fatalf("err = %v, want ErrAudioTooLarge", err)
	}
	if ai.call != 0 {
		t.Error("oversized audio reached the AI service")
	}
}

func TestExecuteRejectsUnsupportedAudioType(t *testing.T) {
	audio := &voice.Audio{Bytes: []byte{1}, MimeType: "application/octet-stream"}
	_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), request(), audio, "r")
	assertValidation(t, err, "audio")
}

func TestExecuteRejectsEmptyAudio(t *testing.T) {
	audio := &voice.Audio{Bytes: nil, MimeType: "audio/m4a"}
	_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), request(), audio, "r")
	assertValidation(t, err, "audio")
}

func TestExecuteRejectsTooManyCandidates(t *testing.T) {
	req := request()
	for len(req.Candidates) <= voice.MaxCandidates {
		req.Candidates = append(req.Candidates, req.Candidates[0])
	}
	_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), req, nil, "r")
	assertValidation(t, err, "candidates")
}

func TestExecuteRejectsNoCandidates(t *testing.T) {
	req := request()
	req.Candidates = nil
	_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), req, nil, "r")
	assertValidation(t, err, "candidates")
}

func TestExecuteRejectsTaxonomyMismatch(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	req := request()
	req.TaxonomyVersion = 2
	_, err := newUseCase(ai).Execute(context.Background(), req, nil, "r")
	assertValidation(t, err, "taxonomy_version")
	if ai.call != 0 {
		t.Error("a stale taxonomy reached the AI service")
	}
}

func TestExecuteRejectsBadCandidateFields(t *testing.T) {
	cases := map[string]func(c *voice.Candidate){
		"candidates[0].amount_minor": func(c *voice.Candidate) { c.AmountMinor = "12.5" },
		"candidates[0].occurred_at":  func(c *voice.Candidate) { c.OccurredAt = "yesterday" },
		"candidates[0].currency":     func(c *voice.Candidate) { c.Currency = "RIAL" },
		"candidates[0].direction":    func(c *voice.Candidate) { c.Direction = "sideways" },
		"candidates[0].label_source": func(c *voice.Candidate) { c.LabelSource = "robot" },
		"candidates[0].row_id":       func(c *voice.Candidate) { c.RowID = " " },
	}
	for want, mutate := range cases {
		t.Run(want, func(t *testing.T) {
			req := request()
			mutate(&req.Candidates[0])
			_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), req, nil, "r")
			assertValidation(t, err, want)
		})
	}
}

func TestExecuteRejectsBadNow(t *testing.T) {
	req := request()
	req.Now = "1405-09-18"
	_, err := newUseCase(&fakeVoiceAI{res: matched()}).Execute(context.Background(), req, nil, "r")
	assertValidation(t, err, "now")
}

func TestExecuteForwardsNow(t *testing.T) {
	ai := &fakeVoiceAI{res: matched()}
	req := request()
	req.Now = "2026-12-09T03:00:00+03:30"
	if _, err := newUseCase(ai).Execute(context.Background(), req, nil, "r"); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if ai.got.Now.IsZero() {
		t.Fatal("now not forwarded")
	}
	// The device's own clock decides what «دیروز» means, so the offset matters.
	if _, offset := ai.got.Now.Zone(); offset != 12600 {
		t.Errorf("zone offset = %d, want +03:30", offset)
	}
}

func TestExecuteAIFailureIsUnavailable(t *testing.T) {
	ai := &fakeVoiceAI{err: errors.New("ai down")}
	_, err := newUseCase(ai).Execute(context.Background(), request(), nil, "r")
	if !errors.Is(err, voice.ErrVoiceUnavailable) {
		t.Fatalf("err = %v, want ErrVoiceUnavailable", err)
	}
}

func TestExecuteWithoutAIClientIsUnavailable(t *testing.T) {
	uc := voice.NewLabelUseCase(nil, fakeScrubber{}, fakeTax{v: 3}, nil)
	_, err := uc.Execute(context.Background(), request(), nil, "r")
	if !errors.Is(err, voice.ErrVoiceUnavailable) {
		t.Fatalf("err = %v, want ErrVoiceUnavailable", err)
	}
}

func TestExecuteNotFoundCarriesNoProposals(t *testing.T) {
	ai := &fakeVoiceAI{res: &ports.VoiceLabelResult{
		Outcome:    ports.VoiceOutcomeNotFound,
		Transcript: "یه چیزی",
		Level:      "none",
	}}
	got, err := newUseCase(ai).Execute(context.Background(), request(), nil, "r")
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if got.Outcome != "not_found" {
		t.Errorf("outcome = %q", got.Outcome)
	}
	// An empty list, never null: the app iterates it without a nil check.
	if got.Proposals == nil || len(got.Proposals) != 0 {
		t.Errorf("proposals = %v, want an empty list", got.Proposals)
	}
	if got.SpokenAmountMinor != "" {
		t.Errorf("spoken amount = %q, want it omitted", got.SpokenAmountMinor)
	}
}

func assertValidation(t *testing.T, err error, wantParam string) {
	t.Helper()
	var valErr *exceptions.ValidationError
	if !errors.As(err, &valErr) {
		t.Fatalf("err = %v, want a validation error", err)
	}
	for _, p := range valErr.InvalidParams {
		if p.Name == wantParam {
			return
		}
	}
	t.Errorf("invalid params = %+v, want one named %q", valErr.InvalidParams, wantParam)
}
