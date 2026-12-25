package ports

import (
	"context"
	"time"
)

// VoiceLabelSource says who last put a label on a candidate row. The AI service
// prefers rows nobody has labelled, so this is ranking input, not decoration.
type VoiceLabelSource string

// The label sources a candidate row can carry.
const (
	VoiceLabelSourceNone VoiceLabelSource = "none"
	VoiceLabelSourceAI   VoiceLabelSource = "ai"
	VoiceLabelSourceUser VoiceLabelSource = "user"
)

// VoiceOutcome is what the AI service made of the phrase.
type VoiceOutcome string

// The outcomes of a voice-label attempt.
const (
	// VoiceOutcomeMatched means one row fits well enough to propose.
	VoiceOutcomeMatched VoiceOutcome = "matched"
	// VoiceOutcomeAmbiguous means several rows fit and the person must choose.
	VoiceOutcomeAmbiguous VoiceOutcome = "ambiguous"
	// VoiceOutcomeNotFound means the phrase was understood but no row fits.
	VoiceOutcomeNotFound VoiceOutcome = "not_found"
	// VoiceOutcomeNotUnderstood means nothing usable came out of the phrase.
	VoiceOutcomeNotUnderstood VoiceOutcome = "not_understood"
)

// VoiceCandidate is one already-recorded transaction offered to the AI service
// as a row the phrase might be about. The device chooses which rows to send and
// scrubs them first: no account numbers, no card numbers, no person names
// (INV-2). Amounts are int64 minor units in Rials (INV-7).
type VoiceCandidate struct {
	RowID           string
	AmountMinor     int64
	Currency        string
	Direction       string // debit | credit
	OccurredAt      time.Time
	MerchantDisplay string
	CategoryID      string
	LabelSource     VoiceLabelSource
	// Note is a short scrubbed description. On a row with no merchant it is the
	// only clue to what the row is, so it is worth sending.
	Note string
}

// VoiceProposal is one row the AI service suggests, with the label it would put
// on it. Nothing is written by this call: the device asks the person first.
type VoiceProposal struct {
	RowID      string
	CategoryID string
	// MerchantKey is the normalized merchant the phrase named, when it named one.
	MerchantKey string
	// MerchantDisplayFA is that merchant as it should be shown, in Persian.
	MerchantDisplayFA string
	// ConfidencePermille is the calibrated confidence (INV-6) as 0..1000, the
	// same unit the classify path uses. No floats cross this boundary.
	ConfidencePermille int
	// ReplacesUserLabel is true when the proposal would overwrite a label the
	// person set by hand. The app warns before applying one of these.
	ReplacesUserLabel bool
	// ReasonFA is a short Persian sentence the app can show as-is.
	ReasonFA string
}

// VoiceLabelResult is the answer to one voice-label request.
type VoiceLabelResult struct {
	Outcome VoiceOutcome
	// Transcript is what the audio was heard as, echoed back so the app can
	// show the person what it thought they said.
	Transcript string
	// Proposals is ordered best-first. Empty unless the outcome is matched or
	// ambiguous.
	Proposals []VoiceProposal
	// SpokenAmountMinor is the amount our reader took from the phrase, in minor
	// units, or nil when the phrase named none. Echoed so the app can show what
	// was heard rather than only what was matched. A pointer, because "no amount
	// was said" and "zero" are different answers.
	SpokenAmountMinor *int64
	// SpokenMerchantText is the merchant wording heard in the phrase.
	SpokenMerchantText string
	// Provenance, all four fields required by INV-6.
	Level         string // cache | dictionary | retrieval | llm | none
	ModelID       string
	PromptVersion string
	STTModelID    string
}

// VoiceAudio is one recorded phrase.
type VoiceAudio struct {
	Bytes    []byte
	MimeType string
}

// VoiceLabelRequest asks the AI service which of these rows the phrase is about.
// Exactly one of Audio and Transcript carries the phrase.
type VoiceLabelRequest struct {
	Audio      *VoiceAudio
	Transcript string
	Candidates []VoiceCandidate
	// TaxonomyVersion is the device's taxonomy. A mismatch is an error, not a
	// silent downgrade: a category id means nothing across versions.
	TaxonomyVersion int
	RequestID       string
	Now             time.Time
}

// AIVoiceLabel calls the AI service's VoiceLabelService. Any error means "AI
// unavailable" to the caller; the adapter applies the circuit breaker.
type AIVoiceLabel interface {
	ResolveVoiceLabel(ctx context.Context, req VoiceLabelRequest) (*VoiceLabelResult, error)
}
