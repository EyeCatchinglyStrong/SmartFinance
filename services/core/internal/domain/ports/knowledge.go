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

// CategoryMatch is a taxonomy category close to a search query.
type CategoryMatch struct {
	CategoryID    string
	ScorePermille int // ranking only, not a calibrated confidence
}

// MerchantMatch is a dictionary merchant close to a search query.
type MerchantMatch struct {
	MerchantKey   string
	Text          string
	CategoryID    string
	ScorePermille int
}

// SemanticSearchResult is what a natural-language query means in the catalog.
type SemanticSearchResult struct {
	Categories []CategoryMatch
	Merchants  []MerchantMatch
	ModelID    string // embedding model and revision (INV-6)
}

// AIKnowledge calls the AI service's KnowledgeService. Any error means "AI
// unavailable" to the caller; the circuit breaker is applied by the adapter.
type AIKnowledge interface {
	DictionaryDelta(ctx context.Context, sinceVersion int64, taxonomyVersion int) (*DictionaryDelta, error)
	SemanticSearch(ctx context.Context, query string, limit, taxonomyVersion int) (*SemanticSearchResult, error)
}
