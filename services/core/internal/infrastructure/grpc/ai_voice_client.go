package grpc

import (
	"context"
	"time"

	"google.golang.org/protobuf/types/known/timestamppb"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

// VoiceTimeout bounds VoiceLabelService.ResolveVoiceLabel. It is the longest of
// the AI deadlines on purpose: the call may transcribe audio and then ask an LLM
// which row the phrase is about, and a person is holding a phone waiting for the
// answer. The AI service's own budget is smaller, so this is the outer bound,
// not the expected latency.
const VoiceTimeout = 25 * time.Second

// ResolveVoiceLabel implements ports.AIVoiceLabel.
func (a *AIClient) ResolveVoiceLabel(ctx context.Context, req ports.VoiceLabelRequest) (*ports.VoiceLabelResult, error) {
	pb := &aiv1.ResolveVoiceLabelRequest{
		TaxonomyVersion: int32(req.TaxonomyVersion),
		RequestId:       req.RequestID,
		Candidates:      make([]*aiv1.CandidateTransaction, len(req.Candidates)),
	}
	if !req.Now.IsZero() {
		pb.Now = timestamppb.New(req.Now)
	}
	switch {
	case req.Audio != nil:
		pb.Input = &aiv1.ResolveVoiceLabelRequest_Audio{Audio: &aiv1.VoiceAudio{
			Content:  req.Audio.Bytes,
			MimeType: req.Audio.MimeType,
			Locale:   "fa-IR",
		}}
	default:
		pb.Input = &aiv1.ResolveVoiceLabelRequest_Transcript{Transcript: req.Transcript}
	}
	for i, c := range req.Candidates {
		pb.Candidates[i] = toProtoCandidate(c)
	}

	var resp *aiv1.ResolveVoiceLabelResponse
	err := a.voiceBreaker.Execute(ctx, func(ctx context.Context) error {
		ctx, cancel := context.WithTimeout(ctx, a.voiceTimeout)
		defer cancel()
		var err error
		resp, err = a.voice.ResolveVoiceLabel(ctx, pb)
		return err
	})
	if err != nil {
		return nil, err
	}

	out := &ports.VoiceLabelResult{
		Outcome:            fromProtoOutcome(resp.GetOutcome()),
		Transcript:         resp.GetTranscript(),
		SpokenMerchantText: resp.GetSpokenMerchantText(),
		Level:              fromProtoLevel(resp.GetLevel()),
		ModelID:            resp.GetModelId(),
		PromptVersion:      resp.GetPromptVersion(),
		STTModelID:         resp.GetSttModelId(),
	}
	if resp.SpokenAmountMinor != nil {
		amount := resp.GetSpokenAmountMinor()
		out.SpokenAmountMinor = &amount
	}
	for _, p := range resp.GetProposals() {
		out.Proposals = append(out.Proposals, ports.VoiceProposal{
			RowID:              p.GetRowId(),
			CategoryID:         p.GetCategoryId(),
			MerchantKey:        p.GetMerchantKey(),
			MerchantDisplayFA:  p.GetMerchantDisplayFa(),
			ConfidencePermille: permille(p.GetConfidence()),
			ReplacesUserLabel:  p.GetReplacesUserLabel(),
			ReasonFA:           p.GetReasonFa(),
		})
	}
	return out, nil
}

func toProtoCandidate(c ports.VoiceCandidate) *aiv1.CandidateTransaction {
	out := &aiv1.CandidateTransaction{
		RowId:           c.RowID,
		AmountMinor:     c.AmountMinor,
		Currency:        c.Currency,
		Direction:       toProtoDirection(c.Direction),
		MerchantDisplay: c.MerchantDisplay,
		CategoryId:      c.CategoryID,
		LabelSource:     toProtoLabelSource(c.LabelSource),
		Note:            c.Note,
	}
	if !c.OccurredAt.IsZero() {
		out.OccurredAt = timestamppb.New(c.OccurredAt)
	}
	return out
}

func toProtoLabelSource(s ports.VoiceLabelSource) aiv1.LabelSource {
	switch s {
	case ports.VoiceLabelSourceNone:
		return aiv1.LabelSource_LABEL_SOURCE_NONE
	case ports.VoiceLabelSourceAI:
		return aiv1.LabelSource_LABEL_SOURCE_AI
	case ports.VoiceLabelSourceUser:
		return aiv1.LabelSource_LABEL_SOURCE_USER
	default:
		return aiv1.LabelSource_LABEL_SOURCE_UNSPECIFIED
	}
}

// fromProtoOutcome maps the wire outcome. An unknown or unset outcome is read as
// not_understood: proposing nothing is the safe reading, since the caller writes
// nothing without the person's confirmation either way.
func fromProtoOutcome(o aiv1.VoiceOutcome) ports.VoiceOutcome {
	switch o {
	case aiv1.VoiceOutcome_VOICE_OUTCOME_MATCHED:
		return ports.VoiceOutcomeMatched
	case aiv1.VoiceOutcome_VOICE_OUTCOME_AMBIGUOUS:
		return ports.VoiceOutcomeAmbiguous
	case aiv1.VoiceOutcome_VOICE_OUTCOME_NOT_FOUND:
		return ports.VoiceOutcomeNotFound
	default:
		return ports.VoiceOutcomeNotUnderstood
	}
}
