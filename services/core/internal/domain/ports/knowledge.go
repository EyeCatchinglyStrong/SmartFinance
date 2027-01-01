package ports

import "context"

// DictionaryEntry is one merchant-dictionary row (feature 007 FR-024).
type DictionaryEntry struct {
	MerchantKey string
	CategoryID  string
	Version     int64 // dictionary version in which the entry last changed
	Deleted     bool
}

// DictionaryDelta is the AI service's answer to "what changed since version N".
type DictionaryDelta struct {
	Entries        []DictionaryEntry
	CurrentVersion int64
	// FullSnapshot is true when the caller's version was too old: replace the
	// local state instead of applying the entries as a delta.
	FullSnapshot bool
}

// MerchantMatch is a dictionary merchant that a search query means.
type MerchantMatch struct {
	MerchantKey   string
	Text          string
	CategoryID    string
	ScorePermille int // ranking only, not a calibrated confidence
}

// LedgerQuery is a question about the caller's own transactions, such as
// "coffee last month over 200 thousand toman".
type LedgerQuery struct {
	Text   string // scrubbed (INV-2)
	Locale string // fa | en
	// TodayJalali is the device's day as YYYY-MM-DD, which "last month" counts from.
	TodayJalali     string
	TaxonomyVersion int
}

// LedgerInterpretation is the filter a LedgerQuery asks for. The ledger is on the
// device, which applies it. A row matches when it passes every part that is set;
// within a list one entry is enough.
type LedgerInterpretation struct {
	CategoryIDs []string
	Merchants   []MerchantMatch
	Direction   string // debit | credit | empty for both
	// First and last day, both included, as YYYY-MM-DD. Empty: no limit.
	JalaliFrom string
	JalaliTo   string
	// Rials (INV-7), both included. 0: no limit.
	AmountMinMinor int64
	AmountMaxMinor int64
	// TextTerms are names to look for in a row's text.
	TextTerms []string

	ExplanationFA      string
	ConfidencePermille int
	// Provenance (INV-6): the LLM, the embedding model, or "rules" when no model
	// was needed. PromptVersion is empty unless the LLM answered.
	ModelID       string
	PromptVersion string
}

// AIKnowledge reads the merchant dictionary from the AI service. Any error means
// "AI unavailable" to the caller; the circuit breaker is applied by the adapter.
type AIKnowledge interface {
	DictionaryDelta(ctx context.Context, sinceVersion int64, taxonomyVersion int) (*DictionaryDelta, error)
}

// AILedgerSearch turns a question into a filter. Any error means that the device
// should search its rows as plain text.
type AILedgerSearch interface {
	InterpretLedgerQuery(ctx context.Context, q LedgerQuery) (*LedgerInterpretation, error)
}
