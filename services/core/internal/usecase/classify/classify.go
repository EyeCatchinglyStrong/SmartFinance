// Package classify holds the classification use cases (feature 007).
package classify

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// Limits and timings from FR-020.
const (
	MaxItems         = 50
	UserDailyQuota   = 300
	GuestDailyQuota  = 150
	AIDeadline       = 3 * time.Second
	IdempotencyTTL   = 24 * time.Hour
	maxIdempotencyID = 64
	maxTextLen       = 128
	maxItemIDLen     = 40
	maxBankIDLen     = 32
	maxAmountBucket  = 18
	levelNone        = "none"
)

// tehran is Iran's fixed offset (no daylight saving since 2022). Quotas reset
// at midnight there.
var tehran = time.FixedZone("IRST", 3*3600+1800)

var validLevels = map[string]bool{"cache": true, "dictionary": true, "retrieval": true, "llm": true, "none": true}
var validTxnTypes = map[string]bool{"purchase": true, "transfer_in": true, "transfer_out": true, "atm": true, "fee": true, "salary": true, "refund": true, "other": true}

// Caller identifies who is asking. Quota is counted per device.
type Caller struct {
	DeviceID string
	// UserID is empty for guests. Feedback is attributed to the user when
	// there is one, so deleting the account can remove the votes.
	UserID string
	Guest  bool
}

// Item is one item of POST /v1/classify (openapi ClassifyItem).
type Item struct {
	ItemID       string `json:"item_id"`
	MerchantText string `json:"merchant_text"`
	MerchantKey  string `json:"merchant_key"`
	Direction    string `json:"direction"`
	AmountBucket int    `json:"amount_bucket"`
	BankID       string `json:"bank_id,omitempty"`
	TxnType      string `json:"txn_type"`
	Locale       string `json:"locale,omitempty"`
}

// Request is the body of POST /v1/classify plus the Idempotency-Key header.
type Request struct {
	TaxonomyVersion int    `json:"taxonomy_version"`
	Items           []Item `json:"items"`
	IdempotencyKey  string `json:"-"`
}

// Alternative is a runner-up category in a prediction.
type Alternative struct {
	CategoryID string  `json:"category_id"`
	Confidence float64 `json:"confidence"`
}

// Prediction is one entry of ClassifyResponse (openapi PredictionDto).
type Prediction struct {
	ItemID        string        `json:"item_id"`
	CategoryID    *string       `json:"category_id"`
	Confidence    float64       `json:"confidence"`
	Level         string        `json:"level"`
	ModelID       string        `json:"model_id,omitempty"`
	PromptVersion string        `json:"prompt_version,omitempty"`
	Alternatives  []Alternative `json:"alternatives,omitempty"`
}

// Response is ClassifyResponse.
type Response struct {
	Predictions []Prediction `json:"predictions"`
}

// Result is what Execute returns. Body is the exact JSON to send, so a replay
// is byte for byte the first response.
type Result struct {
	Response  Response
	Body      []byte
	Remaining int  // items left in today's quota
	Replayed  bool // true when Body came from the idempotency store
	Degraded  bool // true when the AI service did not answer
}

// QuotaExceededError is returned when the daily quota would be passed (429).
type QuotaExceededError struct {
	Limit      int
	Remaining  int
	RetryAfter time.Duration
}

func (e *QuotaExceededError) Error() string {
	return fmt.Sprintf("daily classification quota of %d items exceeded (%d left)", e.Limit, e.Remaining)
}

// TaxonomyVersions reports the taxonomy version core currently serves.
type TaxonomyVersions interface {
	LatestVersion(ctx context.Context) (int, error)
}

// Metrics receives the FR-026 classification metrics. The observability
// registry satisfies it; a nil Metrics records nothing.
type Metrics interface {
	// IncClassifyPredictions adds n predictions at a cascade level.
	IncClassifyPredictions(level string, n int)
	// ObserveClassifyLatency records the duration of one classification call.
	ObserveClassifyLatency(seconds float64)
}

// UseCase implements POST /v1/classify (FR-020).
type UseCase struct {
	metrics  Metrics
	ai       ports.AIClassifier
	scrub    ports.Scrubber
	quota    ports.QuotaStore
	idem     ports.IdempotencyStore
	taxonomy TaxonomyVersions
	log      *slog.Logger
	now      func() time.Time
	deadline time.Duration
}

// New builds the use case. A nil logger discards logs.
func New(ai ports.AIClassifier, scrub ports.Scrubber, quota ports.QuotaStore, idem ports.IdempotencyStore, taxonomy TaxonomyVersions, log *slog.Logger) *UseCase {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &UseCase{ai: ai, scrub: scrub, quota: quota, idem: idem, taxonomy: taxonomy, log: log, now: time.Now, deadline: AIDeadline}
}

// WithMetrics sets where the use case reports metrics and returns u. Only
// fresh classifications are reported: replays and rejected requests are not.
func (u *UseCase) WithMetrics(m Metrics) *UseCase {
	u.metrics = m
	return u
}

// record reports one finished classification (answered or degraded).
func (u *UseCase) record(start time.Time, resp Response) {
	if u.metrics == nil {
		return
	}
	counts := map[string]int{}
	for _, p := range resp.Predictions {
		counts[p.Level]++
	}
	for level, n := range counts {
		u.metrics.IncClassifyPredictions(level, n)
	}
	u.metrics.ObserveClassifyLatency(time.Since(start).Seconds())
}

// Execute classifies the items.
//
// Order: validate; replay a stored response for the same key (a different
// request under the same key is a conflict); check the taxonomy version;
// take quota; scrub; call the AI service with a 3 s deadline. If the AI
// service fails for any reason (down, timeout, circuit open) every item gets
// level "none", the quota is given back, and the response is not stored, so a
// retry with the same key can still succeed.
func (u *UseCase) Execute(ctx context.Context, caller Caller, req Request) (*Result, error) {
	start := time.Now()
	if err := validate(req); err != nil {
		return nil, err
	}
	hash, err := requestHash(req)
	if err != nil {
		return nil, err
	}

	idemKey := "classify|" + req.IdempotencyKey
	rec, token, err := reserve(ctx, u.idem, caller.DeviceID, idemKey, hash)
	if err != nil {
		return nil, err
	}
	if rec != nil {
		var resp Response
		if err := json.Unmarshal(rec.Body, &resp); err != nil {
			return nil, fmt.Errorf("decode stored response: %w", err)
		}
		return &Result{Response: resp, Body: rec.Body, Replayed: true}, nil
	}
	// Every path that does not store a response frees the key for a retry.
	answered := false
	defer func() {
		if !answered {
			unlock(ctx, u.idem, caller.DeviceID, idemKey, token, u.log)
		}
	}()

	latest, err := u.taxonomy.LatestVersion(ctx)
	if err != nil {
		return nil, fmt.Errorf("read taxonomy version: %w", err)
	}
	if req.TaxonomyVersion != latest {
		return nil, exceptions.NewValidationError("taxonomy version mismatch",
			exceptions.InvalidParam{Name: "taxonomy_version", Reason: fmt.Sprintf("must be the current version %d", latest)})
	}

	now := u.now()
	day := now.In(tehran).Format("2006-01-02")
	limit := UserDailyQuota
	if caller.Guest {
		limit = GuestDailyQuota
	}
	n := len(req.Items)
	remaining, ok, err := u.quota.Consume(ctx, caller.DeviceID, day, n, limit)
	if err != nil {
		return nil, fmt.Errorf("consume quota: %w", err)
	}
	if !ok {
		return nil, &QuotaExceededError{Limit: limit, Remaining: remaining, RetryAfter: untilNextDay(now)}
	}

	items := make([]ports.ClassifyItem, n)
	for i, it := range req.Items {
		items[i] = ports.ClassifyItem{
			ItemID:       it.ItemID,
			MerchantText: u.scrub.Scrub(it.MerchantText),
			MerchantKey:  u.scrub.Scrub(it.MerchantKey),
			Direction:    it.Direction,
			AmountBucket: it.AmountBucket,
			BankID:       it.BankID,
			TxnType:      it.TxnType,
			Locale:       localeOrDefault(it.Locale),
		}
	}

	aiCtx, cancel := context.WithTimeout(ctx, u.deadline)
	defer cancel()
	preds, aiErr := u.ai.Classify(aiCtx, req.TaxonomyVersion, items)
	if aiErr != nil {
		u.log.Warn("classification unavailable; answering level none", "error", aiErr, "items", n)
		relCtx, relCancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
		rerr := u.quota.Release(relCtx, caller.DeviceID, day, n)
		relCancel()
		if rerr != nil {
			u.log.Error("could not release quota", "error", rerr)
		} else {
			remaining += n
		}
		resp := none(req.Items)
		body, err := json.Marshal(resp)
		if err != nil {
			return nil, fmt.Errorf("encode response: %w", err)
		}
		u.record(start, resp)
		return &Result{Response: resp, Body: body, Remaining: remaining, Degraded: true}, nil
	}

	resp := assemble(req.Items, preds)
	body, err := json.Marshal(resp)
	if err != nil {
		return nil, fmt.Errorf("encode response: %w", err)
	}
	// The work is done: even if storing fails, the lock stays until it expires
	// so an immediate retry cannot take quota twice.
	answered = true
	if err := u.idem.Complete(ctx, caller.DeviceID, idemKey, ports.IdempotencyRecord{RequestHash: hash, Body: body}, IdempotencyTTL); err != nil {
		// The caller still gets its answer; only replay protection is lost.
		u.log.Error("could not store idempotent response", "error", err)
	}
	u.record(start, resp)
	return &Result{Response: resp, Body: body, Remaining: remaining}, nil
}

func validate(req Request) error {
	return validateRequest(req, MaxItems)
}

// validateRequest checks the Idempotency-Key, taxonomy version and items.
// maxItems is 50 for POST /v1/classify and 500 for POST /v1/classify/jobs.
func validateRequest(req Request, maxItems int) error {
	var bad []exceptions.InvalidParam
	add := func(name, reason string) { bad = append(bad, exceptions.InvalidParam{Name: name, Reason: reason}) }

	if req.IdempotencyKey == "" || len(req.IdempotencyKey) > maxIdempotencyID {
		add("Idempotency-Key", fmt.Sprintf("required, at most %d characters", maxIdempotencyID))
	}
	if req.TaxonomyVersion < 1 {
		add("taxonomy_version", "must be a positive integer")
	}
	if len(req.Items) == 0 || len(req.Items) > maxItems {
		add("items", fmt.Sprintf("must contain 1 to %d items", maxItems))
	}
	seen := map[string]bool{}
	for i, it := range req.Items {
		field := func(name string) string { return fmt.Sprintf("items[%d].%s", i, name) }
		if it.ItemID == "" || len(it.ItemID) > maxItemIDLen {
			add(field("item_id"), fmt.Sprintf("required, at most %d characters", maxItemIDLen))
		} else if seen[it.ItemID] {
			add(field("item_id"), "must be unique within the request")
		}
		seen[it.ItemID] = true
		if it.MerchantText == "" || len([]rune(it.MerchantText)) > maxTextLen {
			add(field("merchant_text"), fmt.Sprintf("required, at most %d characters", maxTextLen))
		}
		if it.MerchantKey == "" || len([]rune(it.MerchantKey)) > maxTextLen {
			add(field("merchant_key"), fmt.Sprintf("required, at most %d characters", maxTextLen))
		}
		if it.Direction != "debit" && it.Direction != "credit" {
			add(field("direction"), "must be debit or credit")
		}
		if it.AmountBucket < 0 || it.AmountBucket > maxAmountBucket {
			add(field("amount_bucket"), fmt.Sprintf("must be between 0 and %d", maxAmountBucket))
		}
		if len(it.BankID) > maxBankIDLen {
			add(field("bank_id"), fmt.Sprintf("at most %d characters", maxBankIDLen))
		}
		if !validTxnTypes[it.TxnType] {
			add(field("txn_type"), "unknown transaction type")
		}
		if it.Locale != "" && it.Locale != "fa" && it.Locale != "en" {
			add(field("locale"), "must be fa or en")
		}
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid classify request", bad...)
	}
	return nil
}

func requestHash(req Request) (string, error) {
	b, err := json.Marshal(req)
	if err != nil {
		return "", fmt.Errorf("hash request: %w", err)
	}
	return hashBytes(b), nil
}

// hashBytes is the hex SHA-256 used to compare requests under one
// Idempotency-Key.
func hashBytes(b []byte) string {
	sum := sha256.Sum256(b)
	return hex.EncodeToString(sum[:])
}

func localeOrDefault(l string) string {
	if l == "" {
		return "fa"
	}
	return l
}

// untilNextDay is the time to the next midnight in Tehran.
func untilNextDay(now time.Time) time.Duration {
	t := now.In(tehran)
	next := time.Date(t.Year(), t.Month(), t.Day()+1, 0, 0, 0, 0, tehran)
	return next.Sub(t)
}

// none answers every item with level "none".
func none(items []Item) Response {
	preds := make([]Prediction, len(items))
	for i, it := range items {
		preds[i] = Prediction{ItemID: it.ItemID, Level: levelNone}
	}
	return Response{Predictions: preds}
}

// assemble returns exactly one prediction per request item, in request order.
// Items the AI service skipped, duplicated or labelled with an unknown level
// come back as "none"; extra predictions are dropped.
func assemble(items []Item, preds []ports.ClassifyPrediction) Response {
	byID := make(map[string]ports.ClassifyPrediction, len(preds))
	for _, p := range preds {
		if _, dup := byID[p.ItemID]; !dup {
			byID[p.ItemID] = p
		}
	}
	out := make([]Prediction, len(items))
	for i, it := range items {
		p, ok := byID[it.ItemID]
		if !ok || !validLevels[p.Level] {
			out[i] = Prediction{ItemID: it.ItemID, Level: levelNone}
			continue
		}
		pred := Prediction{
			ItemID:        it.ItemID,
			CategoryID:    p.CategoryID,
			Confidence:    permilleToUnit(p.ConfidencePermille),
			Level:         p.Level,
			ModelID:       p.ModelID,
			PromptVersion: p.PromptVersion,
		}
		if p.Level == levelNone {
			pred.CategoryID, pred.Confidence = nil, 0
		}
		for _, a := range p.Alternatives {
			if len(pred.Alternatives) == 3 {
				break
			}
			pred.Alternatives = append(pred.Alternatives, Alternative{CategoryID: a.CategoryID, Confidence: permilleToUnit(a.ConfidencePermille)})
		}
		out[i] = pred
	}
	return Response{Predictions: out}
}

// permilleToUnit converts a 0..1000 confidence to the 0..1 value the API
// returns. Out-of-range input is clamped.
func permilleToUnit(v int) float64 {
	switch {
	case v < 0:
		return 0
	case v > 1000:
		return 1
	}
	return float64(v) / 1000
}

// IsQuotaExceeded reports whether err is a *QuotaExceededError.
func IsQuotaExceeded(err error) (*QuotaExceededError, bool) {
	var q *QuotaExceededError
	if errors.As(err, &q) {
		return q, true
	}
	return nil, false
}
