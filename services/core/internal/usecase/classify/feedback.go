package classify

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"log/slog"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// Feedback constants (FR-023).
const (
	// FeedbackSubmittedRoutingKey is published by core and consumed by the AI
	// service, which counts votes per merchant.
	FeedbackSubmittedRoutingKey = "feedback.submitted"
	// FeedbackDailyLimit is the most votes one device may send per day.
	FeedbackDailyLimit = 50

	maxModelRefLen = 128
	maxLevelLen    = 32
	// feedbackQuotaPrefix keeps feedback counters apart from classify counters
	// in the shared QuotaStore.
	feedbackQuotaPrefix = "feedback|"
)

// ContributorHasher turns an identifier into the keyed hash the AI service
// counts votes by. It is HMAC-SHA256 with FEEDBACK_HMAC_KEY, so the raw id
// never leaves core (account.HMACHasher implements it).
type ContributorHasher interface {
	Sum(id string) []byte
}

// CategoryLookup says whether a category id exists in a taxonomy version.
type CategoryLookup interface {
	Exists(ctx context.Context, taxonomyVersion int, categoryID string) (bool, error)
}

// FeedbackRequest is the body of POST /v1/feedback plus the Idempotency-Key
// header (openapi FeedbackRequest).
type FeedbackRequest struct {
	MerchantText    string  `json:"merchant_text"`
	MerchantKey     string  `json:"merchant_key"`
	FromCategoryID  *string `json:"from_category_id"`
	ToCategoryID    string  `json:"to_category_id"`
	FromLevel       string  `json:"from_level"`
	ModelRef        string  `json:"model_ref"`
	TaxonomyVersion int     `json:"taxonomy_version"`
	IdempotencyKey  string  `json:"-"`
}

// Feedback implements POST /v1/feedback: an anonymous category correction vote.
type Feedback struct {
	uow        ports.UnitOfWork
	contrib    ContributorHasher
	scrub      ports.Scrubber
	quota      ports.QuotaStore
	idem       ports.IdempotencyStore
	taxonomy   TaxonomyVersions
	categories CategoryLookup
	log        *slog.Logger
	now        func() time.Time
	newEventID func() string
}

// NewFeedback builds the use case. A nil logger discards logs.
func NewFeedback(uow ports.UnitOfWork, contrib ContributorHasher, scrub ports.Scrubber, quota ports.QuotaStore, idem ports.IdempotencyStore, taxonomy TaxonomyVersions, categories CategoryLookup, log *slog.Logger) *Feedback {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &Feedback{
		uow: uow, contrib: contrib, scrub: scrub, quota: quota, idem: idem, taxonomy: taxonomy, categories: categories, log: log,
		now:        time.Now,
		newEventID: func() string { return uuidv7.New().String() },
	}
}

// feedbackData is the protojson form of smartfinance.events.v1.FeedbackSubmitted.
type feedbackData struct {
	ContributorHMAC string `json:"contributorHmac"`
	MerchantKey     string `json:"merchantKey"`
	MerchantText    string `json:"merchantText"`
	FromCategoryID  string `json:"fromCategoryId,omitempty"`
	ToCategoryID    string `json:"toCategoryId"`
	FromLevel       string `json:"fromLevel,omitempty"`
	ModelRef        string `json:"modelRef,omitempty"`
	TaxonomyVersion int    `json:"taxonomyVersion"`
}

// Submit records one vote.
//
// Order: validate; accept a replay of the same Idempotency-Key without doing
// anything again (a different vote under the same key is a conflict); check the
// taxonomy version and category ids; take one unit of the device's daily
// quota; scrub; write the feedback.submitted outbox event. If the write fails
// the quota unit is given back, so a retry with the same key still works.
//
// The event carries HMAC(FEEDBACK_HMAC_KEY, user id, or device id for guests)
// and no raw identifier, amount or date (INV-2).
func (f *Feedback) Submit(ctx context.Context, caller Caller, req FeedbackRequest) error {
	if err := validateFeedback(req); err != nil {
		return err
	}
	hash, err := feedbackHash(req)
	if err != nil {
		return err
	}

	idemKey := "feedback|" + req.IdempotencyKey
	rec, err := f.idem.Get(ctx, caller.DeviceID, idemKey)
	if err != nil {
		return fmt.Errorf("read idempotency record: %w", err)
	}
	if rec != nil {
		if rec.RequestHash != hash {
			return exceptions.NewConflictError("Idempotency-Key was already used with a different request")
		}
		return nil
	}

	if err := f.checkTaxonomy(ctx, req); err != nil {
		return err
	}

	now := f.now()
	day := now.In(tehran).Format("2006-01-02")
	subject := feedbackQuotaPrefix + caller.DeviceID
	remaining, ok, err := f.quota.Consume(ctx, subject, day, 1, FeedbackDailyLimit)
	if err != nil {
		return fmt.Errorf("consume quota: %w", err)
	}
	if !ok {
		return &QuotaExceededError{Limit: FeedbackDailyLimit, Remaining: remaining, RetryAfter: untilNextDay(now)}
	}

	contributor := caller.UserID
	if contributor == "" {
		contributor = caller.DeviceID
	}
	data := feedbackData{
		ContributorHMAC: base64.StdEncoding.EncodeToString(f.contrib.Sum(contributor)),
		MerchantKey:     f.scrub.Scrub(req.MerchantKey),
		MerchantText:    f.scrub.Scrub(req.MerchantText),
		ToCategoryID:    req.ToCategoryID,
		FromLevel:       req.FromLevel,
		ModelRef:        req.ModelRef,
		TaxonomyVersion: req.TaxonomyVersion,
	}
	if req.FromCategoryID != nil {
		data.FromCategoryID = *req.FromCategoryID
	}
	payload, err := json.Marshal(data)
	if err != nil {
		f.release(ctx, subject, day)
		return fmt.Errorf("encode event: %w", err)
	}

	err = f.uow.WithTransaction(func(r ports.RepositoryFactory) error {
		return r.Outbox().Create(ctx, &entities.OutboxEvent{
			ID:         uuidv7.New(),
			EventID:    f.newEventID(),
			Topic:      EventsExchange,
			RoutingKey: FeedbackSubmittedRoutingKey,
			Payload:    payload,
			Status:     enums.OutboxStatusPending,
			CreatedAt:  now,
		})
	})
	if err != nil {
		f.release(ctx, subject, day)
		return fmt.Errorf("write feedback event: %w", err)
	}

	if err := f.idem.Put(ctx, caller.DeviceID, idemKey, ports.IdempotencyRecord{RequestHash: hash}, IdempotencyTTL); err != nil {
		// The vote is already queued; only replay protection is lost.
		f.log.Error("could not store idempotency record", "error", err)
	}
	return nil
}

func (f *Feedback) release(ctx context.Context, subject, day string) {
	relCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
	defer cancel()
	if err := f.quota.Release(relCtx, subject, day, 1); err != nil {
		f.log.Error("could not release feedback quota", "error", err)
	}
}

func (f *Feedback) checkTaxonomy(ctx context.Context, req FeedbackRequest) error {
	latest, err := f.taxonomy.LatestVersion(ctx)
	if err != nil {
		return fmt.Errorf("read taxonomy version: %w", err)
	}
	if req.TaxonomyVersion != latest {
		return exceptions.NewValidationError("taxonomy version mismatch",
			exceptions.InvalidParam{Name: "taxonomy_version", Reason: fmt.Sprintf("must be the current version %d", latest)})
	}
	type check struct{ name, id string }
	checks := []check{{"to_category_id", req.ToCategoryID}}
	if req.FromCategoryID != nil {
		checks = append(checks, check{"from_category_id", *req.FromCategoryID})
	}
	var bad []exceptions.InvalidParam
	for _, c := range checks {
		ok, err := f.categories.Exists(ctx, req.TaxonomyVersion, c.id)
		if err != nil {
			return fmt.Errorf("look up category: %w", err)
		}
		if !ok {
			bad = append(bad, exceptions.InvalidParam{Name: c.name, Reason: "unknown category"})
		}
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid feedback", bad...)
	}
	return nil
}

func validateFeedback(req FeedbackRequest) error {
	var bad []exceptions.InvalidParam
	add := func(name, reason string) { bad = append(bad, exceptions.InvalidParam{Name: name, Reason: reason}) }

	if req.IdempotencyKey == "" || len(req.IdempotencyKey) > maxIdempotencyID {
		add("Idempotency-Key", fmt.Sprintf("required, at most %d characters", maxIdempotencyID))
	}
	if req.MerchantText == "" || len([]rune(req.MerchantText)) > maxTextLen {
		add("merchant_text", fmt.Sprintf("required, at most %d characters", maxTextLen))
	}
	if req.MerchantKey == "" || len([]rune(req.MerchantKey)) > maxTextLen {
		add("merchant_key", fmt.Sprintf("required, at most %d characters", maxTextLen))
	}
	if req.ToCategoryID == "" {
		add("to_category_id", "required")
	}
	if req.FromCategoryID != nil && *req.FromCategoryID == req.ToCategoryID {
		add("to_category_id", "must differ from from_category_id")
	}
	if len(req.FromLevel) > maxLevelLen {
		add("from_level", fmt.Sprintf("at most %d characters", maxLevelLen))
	}
	if len([]rune(req.ModelRef)) > maxModelRefLen {
		add("model_ref", fmt.Sprintf("at most %d characters", maxModelRefLen))
	}
	if req.TaxonomyVersion < 1 {
		add("taxonomy_version", "must be a positive integer")
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid feedback", bad...)
	}
	return nil
}

func feedbackHash(req FeedbackRequest) (string, error) {
	b, err := json.Marshal(req)
	if err != nil {
		return "", fmt.Errorf("hash request: %w", err)
	}
	return hashBytes(b), nil
}
