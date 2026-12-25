// Package voice implements POST /v1/voice/label (feature 022): a spoken Persian
// phrase is resolved to one of the caller's own transactions, as a proposal to
// label it. Nothing is written here. The device writes locally once the person
// confirms (INV-3), so this use case is a read: it validates, scrubs again, and
// asks the AI service.
package voice

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// Limits from openapi.yaml and ADR-0017.
const (
	// MaxCandidates is the shortlist size. The cap is a privacy decision as much
	// as a cost one: the fewer rows leave the device, the less there is to leak.
	MaxCandidates = 25
	// MaxAudioBytes is about 30 seconds of speech. The AI service enforces the
	// same bound; this one keeps an oversized body from crossing the network
	// twice.
	MaxAudioBytes = 1 << 20
	maxTranscript = 300
	maxNote       = 120
	maxMerchant   = 120
	maxRowID      = 64
)

// ErrVoiceUnavailable is returned when the AI service cannot answer. The caller
// renders 503; the app then falls back to its own on-device matcher.
var ErrVoiceUnavailable = errors.New("voice labelling unavailable")

// ErrAudioTooLarge is returned for a recording over MaxAudioBytes. The caller
// renders 413.
var ErrAudioTooLarge = errors.New("audio too large")

// allowedAudioTypes are the container types the STT provider accepts.
var allowedAudioTypes = map[string]bool{
	"audio/mp4":  true,
	"audio/m4a":  true,
	"audio/mpeg": true,
	"audio/ogg":  true,
	"audio/wav":  true,
	"audio/webm": true,
}

// TaxonomyVersions reports the active taxonomy version.
type TaxonomyVersions interface {
	LatestVersion(ctx context.Context) (int, error)
}

// Candidate matches openapi VoiceCandidate. AmountMinor is a decimal string on
// the wire so no client parses money as a float (INV-7).
type Candidate struct {
	RowID           string `json:"row_id"`
	AmountMinor     string `json:"amount_minor"`
	Currency        string `json:"currency"`
	Direction       string `json:"direction,omitempty"`
	OccurredAt      string `json:"occurred_at"`
	MerchantDisplay string `json:"merchant_display,omitempty"`
	CategoryID      string `json:"category_id,omitempty"`
	Note            string `json:"note,omitempty"`
	LabelSource     string `json:"label_source"`
}

// LabelRequest matches openapi VoiceLabelRequest. The audio arrives as a
// separate multipart part, so it is not a field here.
type LabelRequest struct {
	Transcript      string      `json:"transcript,omitempty"`
	Locale          string      `json:"locale,omitempty"`
	Candidates      []Candidate `json:"candidates"`
	TaxonomyVersion int         `json:"taxonomy_version"`
	Now             string      `json:"now,omitempty"`
}

// Audio is the recorded phrase, read from the multipart body by the caller.
type Audio struct {
	Bytes    []byte
	MimeType string
}

// Proposal matches one item of openapi VoiceLabelResponse.proposals.
type Proposal struct {
	RowID             string  `json:"row_id"`
	MerchantKey       string  `json:"merchant_key,omitempty"`
	MerchantDisplayFA string  `json:"merchant_display_fa,omitempty"`
	CategoryID        string  `json:"category_id,omitempty"`
	Confidence        float64 `json:"confidence"`
	ReplacesUserLabel bool    `json:"replaces_user_label"`
	ReasonFA          string  `json:"reason_fa,omitempty"`
}

// LabelResponse matches openapi VoiceLabelResponse.
type LabelResponse struct {
	Transcript         string     `json:"transcript"`
	Outcome            string     `json:"outcome"`
	Proposals          []Proposal `json:"proposals"`
	SpokenAmountMinor  string     `json:"spoken_amount_minor,omitempty"`
	SpokenMerchantText string     `json:"spoken_merchant_text,omitempty"`
	Level              string     `json:"level,omitempty"`
	STTModelID         string     `json:"stt_model_id,omitempty"`
	ModelID            string     `json:"model_id,omitempty"`
	PromptVersion      string     `json:"prompt_version,omitempty"`
}

// LabelUseCase resolves a spoken phrase against a device-supplied shortlist.
type LabelUseCase struct {
	ai       ports.AIVoiceLabel
	scrub    ports.Scrubber
	taxonomy TaxonomyVersions
	log      *slog.Logger
}

// NewLabelUseCase builds a LabelUseCase.
func NewLabelUseCase(ai ports.AIVoiceLabel, scrub ports.Scrubber, taxonomy TaxonomyVersions, log *slog.Logger) *LabelUseCase {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &LabelUseCase{ai: ai, scrub: scrub, taxonomy: taxonomy, log: log}
}

// Execute validates req, scrubs the text that came with it, and asks the AI
// service which row the phrase means.
func (u *LabelUseCase) Execute(ctx context.Context, req LabelRequest, audio *Audio, requestID string) (*LabelResponse, error) {
	if err := validateAudio(audio); err != nil {
		return nil, err
	}
	transcript := strings.TrimSpace(req.Transcript)
	if err := validate(req, transcript, audio); err != nil {
		return nil, err
	}
	if u.taxonomy != nil {
		latest, err := u.taxonomy.LatestVersion(ctx)
		if err != nil {
			return nil, fmt.Errorf("read taxonomy version: %w", err)
		}
		if req.TaxonomyVersion != latest {
			return nil, exceptions.NewValidationError("unsupported taxonomy_version",
				exceptions.InvalidParam{Name: "taxonomy_version", Reason: fmt.Sprintf("must match active taxonomy version %d", latest)})
		}
	}
	if u.ai == nil {
		return nil, ErrVoiceUnavailable
	}

	candidates, err := u.toPortCandidates(req.Candidates)
	if err != nil {
		return nil, err
	}

	call := ports.VoiceLabelRequest{
		Transcript:      u.scrubText(transcript),
		Candidates:      candidates,
		TaxonomyVersion: req.TaxonomyVersion,
		RequestID:       requestID,
	}
	if audio != nil {
		call.Audio = &ports.VoiceAudio{Bytes: audio.Bytes, MimeType: audio.MimeType}
		// Audio wins: when both arrive, the recording is the phrase and any
		// transcript is the device's own guess at it.
		call.Transcript = ""
	}
	if req.Now != "" {
		now, parseErr := time.Parse(time.RFC3339, req.Now)
		if parseErr != nil {
			return nil, exceptions.NewValidationError("invalid now",
				exceptions.InvalidParam{Name: "now", Reason: "must be an RFC 3339 timestamp"})
		}
		call.Now = now
	}

	res, err := u.ai.ResolveVoiceLabel(ctx, call)
	if err != nil {
		// No phrase, transcript or row id is logged: an outage is not a reason to
		// write the user's financial content to disk.
		u.log.Warn("voice label failed",
			slog.String("err", err.Error()),
			slog.Int("candidates", len(candidates)),
			slog.Bool("audio", audio != nil))
		return nil, ErrVoiceUnavailable
	}
	return toResponse(res), nil
}

func (u *LabelUseCase) scrubText(s string) string {
	if s == "" || u.scrub == nil {
		return s
	}
	return u.scrub.Scrub(s)
}

// toPortCandidates parses the wire candidates. Money is parsed from its decimal
// string here and stays int64 from this point on (INV-7). Merchant text and
// notes are scrubbed again even though the device scrubbed them: this is the
// last hop before they leave the process (INV-2).
func (u *LabelUseCase) toPortCandidates(in []Candidate) ([]ports.VoiceCandidate, error) {
	out := make([]ports.VoiceCandidate, 0, len(in))
	for i, c := range in {
		rowID := strings.TrimSpace(c.RowID)
		if rowID == "" || utf8.RuneCountInString(rowID) > maxRowID {
			return nil, candidateError(i, "row_id", "required, at most 64 characters")
		}
		amount, err := strconv.ParseInt(strings.TrimSpace(c.AmountMinor), 10, 64)
		if err != nil {
			return nil, candidateError(i, "amount_minor", "must be a decimal integer string")
		}
		occurred, err := time.Parse(time.RFC3339, c.OccurredAt)
		if err != nil {
			return nil, candidateError(i, "occurred_at", "must be an RFC 3339 timestamp")
		}
		if len(c.Currency) != 3 {
			return nil, candidateError(i, "currency", "must be an ISO 4217 code")
		}
		switch c.Direction {
		case "", "debit", "credit":
		default:
			return nil, candidateError(i, "direction", "must be debit or credit")
		}
		source, ok := labelSource(c.LabelSource)
		if !ok {
			return nil, candidateError(i, "label_source", "must be none, ai or user")
		}
		if utf8.RuneCountInString(c.MerchantDisplay) > maxMerchant {
			return nil, candidateError(i, "merchant_display", "at most 120 characters")
		}
		if utf8.RuneCountInString(c.Note) > maxNote {
			return nil, candidateError(i, "note", "at most 120 characters")
		}
		out = append(out, ports.VoiceCandidate{
			RowID:           rowID,
			AmountMinor:     amount,
			Currency:        strings.ToUpper(c.Currency),
			Direction:       c.Direction,
			OccurredAt:      occurred,
			MerchantDisplay: u.scrubText(c.MerchantDisplay),
			CategoryID:      c.CategoryID,
			LabelSource:     source,
			Note:            u.scrubText(c.Note),
		})
	}
	return out, nil
}

func labelSource(s string) (ports.VoiceLabelSource, bool) {
	switch s {
	case "none":
		return ports.VoiceLabelSourceNone, true
	case "ai":
		return ports.VoiceLabelSourceAI, true
	case "user":
		return ports.VoiceLabelSourceUser, true
	default:
		return "", false
	}
}

func candidateError(i int, field, reason string) error {
	return exceptions.NewValidationError("invalid candidate",
		exceptions.InvalidParam{Name: fmt.Sprintf("candidates[%d].%s", i, field), Reason: reason})
}

func validateAudio(audio *Audio) error {
	if audio == nil {
		return nil
	}
	if len(audio.Bytes) > MaxAudioBytes {
		return ErrAudioTooLarge
	}
	if len(audio.Bytes) == 0 {
		return exceptions.NewValidationError("empty audio",
			exceptions.InvalidParam{Name: "audio", Reason: "recording is empty"})
	}
	if !allowedAudioTypes[strings.ToLower(strings.TrimSpace(audio.MimeType))] {
		return exceptions.NewValidationError("unsupported audio type",
			exceptions.InvalidParam{Name: "audio", Reason: "must be audio/mp4, audio/mpeg, audio/ogg, audio/wav or audio/webm"})
	}
	return nil
}

func validate(req LabelRequest, transcript string, audio *Audio) error {
	var bad []exceptions.InvalidParam
	if audio == nil && transcript == "" {
		bad = append(bad, exceptions.InvalidParam{Name: "transcript", Reason: "required when no audio is sent"})
	}
	if utf8.RuneCountInString(transcript) > maxTranscript {
		bad = append(bad, exceptions.InvalidParam{Name: "transcript", Reason: "at most 300 characters"})
	}
	switch {
	case len(req.Candidates) == 0:
		bad = append(bad, exceptions.InvalidParam{Name: "candidates", Reason: "at least one row is required"})
	case len(req.Candidates) > MaxCandidates:
		bad = append(bad, exceptions.InvalidParam{Name: "candidates", Reason: "at most 25 rows"})
	}
	if req.TaxonomyVersion <= 0 {
		bad = append(bad, exceptions.InvalidParam{Name: "taxonomy_version", Reason: "required"})
	}
	switch req.Locale {
	case "", "fa", "en":
	default:
		bad = append(bad, exceptions.InvalidParam{Name: "locale", Reason: "must be fa or en"})
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid voice label request", bad...)
	}
	return nil
}

func toResponse(res *ports.VoiceLabelResult) *LabelResponse {
	out := &LabelResponse{
		Transcript:         res.Transcript,
		Outcome:            string(res.Outcome),
		Proposals:          make([]Proposal, 0, len(res.Proposals)),
		SpokenMerchantText: res.SpokenMerchantText,
		Level:              res.Level,
		STTModelID:         res.STTModelID,
		ModelID:            res.ModelID,
		PromptVersion:      res.PromptVersion,
	}
	if res.SpokenAmountMinor != nil {
		out.SpokenAmountMinor = strconv.FormatInt(*res.SpokenAmountMinor, 10)
	}
	for _, p := range res.Proposals {
		out.Proposals = append(out.Proposals, Proposal{
			RowID:             p.RowID,
			MerchantKey:       p.MerchantKey,
			MerchantDisplayFA: p.MerchantDisplayFA,
			CategoryID:        p.CategoryID,
			Confidence:        float64(p.ConfidencePermille) / 1000.0,
			ReplacesUserLabel: p.ReplacesUserLabel,
			ReasonFA:          p.ReasonFA,
		})
	}
	return out
}
