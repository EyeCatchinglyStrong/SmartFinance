package ports

import (
	"context"
	"time"
)

// ClassifyItem is one scrubbed transaction description sent for classification.
// It carries no user, device or exact amount (INV-2, proto/ai/v1 rule).
type ClassifyItem struct {
	ItemID       string
	MerchantText string
	MerchantKey  string
	Direction    string // debit | credit
	AmountBucket int    // floor(log10(amount_minor)), never the amount itself
	BankID       string
	TxnType      string
	Locale       string // fa | en
}

// ClassifyAlternative is a runner-up category.
type ClassifyAlternative struct {
	CategoryID         string
	ConfidencePermille int // calibrated confidence in 0..1000 (no floats in domain, INV-7)
}

// ClassifyPrediction is the AI service's answer for one item (INV-6 provenance).
type ClassifyPrediction struct {
	ItemID             string
	CategoryID         *string
	ConfidencePermille int    // calibrated confidence in 0..1000
	Level              string // cache | dictionary | retrieval | llm | none
	ModelID            string
	PromptVersion      string
	Alternatives       []ClassifyAlternative
}

// AIClassifier calls the AI service. Implementations apply the deadline they
// are given, the circuit breaker, and the request-id and trace metadata. Any
// error means "AI unavailable" to the caller.
type AIClassifier interface {
	Classify(ctx context.Context, taxonomyVersion int, items []ClassifyItem) ([]ClassifyPrediction, error)
}

// Scrubber removes personal data (card numbers, IBANs, phones, names) from
// text. Core scrubs again even though the device already did (FR-020).
type Scrubber interface {
	Scrub(text string) string
}

// QuotaStore counts classified items per subject and day.
type QuotaStore interface {
	// Consume adds n items for subject on day (YYYY-MM-DD) unless that would
	// pass limit. It reports whether n items were taken and how many remain.
	// The count must not change when ok is false.
	Consume(ctx context.Context, subject, day string, n, limit int) (remaining int, ok bool, err error)
	// Release gives back n items taken by Consume, for example when the AI
	// service could not answer.
	Release(ctx context.Context, subject, day string, n int) error
}

// IdempotencyRecord is a stored response for an Idempotency-Key.
type IdempotencyRecord struct {
	RequestHash string
	Body        []byte
}

// IdempotencyStore keeps responses per subject and key, and locks a key while
// its first request is running so a concurrent retry cannot repeat the work.
type IdempotencyStore interface {
	// Acquire atomically claims the key. It returns the stored record if the
	// request already finished; otherwise a non-empty lock token if the caller
	// now owns the key; otherwise nil and "" while another request owns it.
	Acquire(ctx context.Context, subject, key string, lockTTL time.Duration) (*IdempotencyRecord, string, error)
	// Complete stores the response and ends the lock.
	Complete(ctx context.Context, subject, key string, rec IdempotencyRecord, ttl time.Duration) error
	// Release drops the lock without storing a response, if token still owns it.
	Release(ctx context.Context, subject, key, token string) error
}

// ClassifyJobRecord is an async classification job kept in Redis for 72 hours
// (FR-021). Only the device that created it may read it.
type ClassifyJobRecord struct {
	ID          string
	DeviceID    string
	Status      string // queued | running | done | failed
	Predictions []ClassifyPrediction
}

// ClassifyJobStore keeps job records. Redis is not part of the Postgres
// transaction, so callers write the record first and remove it when the
// transaction that announces the job fails.
type ClassifyJobStore interface {
	// Put creates or replaces the record and restarts its ttl.
	Put(ctx context.Context, rec ClassifyJobRecord, ttl time.Duration) error
	// Get returns the record, or nil when it does not exist or has expired.
	Get(ctx context.Context, id string) (*ClassifyJobRecord, error)
	Delete(ctx context.Context, id string) error
}
