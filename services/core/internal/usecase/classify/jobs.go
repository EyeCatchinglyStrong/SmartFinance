package classify

import (
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"math"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// Async job constants (FR-021, FR-022).
const (
	// MaxJobItems is the most items one POST /v1/classify/jobs may carry.
	MaxJobItems = 500
	// JobTTL is how long a job and its results stay readable.
	JobTTL = 72 * time.Hour

	// EventsExchange is the topic exchange all events are published to.
	EventsExchange = "sf.events"
	// JobRequestedRoutingKey is published by core and consumed by the AI worker.
	JobRequestedRoutingKey = "classify.job.requested"
	// JobCompletedRoutingKey is published by the AI worker and consumed by core.
	JobCompletedRoutingKey = "classify.job.completed"
	// ResultsConsumer names this consumer in processed_events.
	ResultsConsumer = "core.classify.results"

	// Job statuses (openapi ClassifyJobStatus).
	JobQueued  = "queued"
	JobRunning = "running"
	JobDone    = "done"
	JobFailed  = "failed"
)

// JobStatus is ClassifyJobStatus: the body of POST /v1/classify/jobs (202)
// and GET /v1/classify/jobs/{id}.
type JobStatus struct {
	JobID       string       `json:"job_id"`
	Status      string       `json:"status"`
	Predictions []Prediction `json:"predictions"`
}

// Jobs implements the async classification use cases: create a job, poll it,
// and apply the AI worker's result (FR-021, FR-022).
type Jobs struct {
	uow        ports.UnitOfWork
	store      ports.ClassifyJobStore
	scrub      ports.Scrubber
	idem       ports.IdempotencyStore
	taxonomy   TaxonomyVersions
	log        *slog.Logger
	now        func() time.Time
	newID      func() string
	newEventID func() string
}

// NewJobs builds the use case. A nil logger discards logs.
func NewJobs(uow ports.UnitOfWork, store ports.ClassifyJobStore, scrub ports.Scrubber, idem ports.IdempotencyStore, taxonomy TaxonomyVersions, log *slog.Logger) *Jobs {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &Jobs{
		uow: uow, store: store, scrub: scrub, idem: idem, taxonomy: taxonomy, log: log,
		now:        time.Now,
		newID:      func() string { return uuidv7.New().String() },
		newEventID: func() string { return uuidv7.New().String() },
	}
}

// Create accepts a batch of up to 500 items and queues it for the AI worker.
//
// Order: validate; replay the stored answer for the same Idempotency-Key (a
// different request under the same key is a conflict); check the taxonomy
// version; scrub; write the job record to Redis; then, in one transaction,
// write the classify.job.requested outbox event. Redis cannot join the
// transaction, so if the transaction fails the job record is removed again and
// a retry with the same key starts clean.
func (j *Jobs) Create(ctx context.Context, caller Caller, req Request) (*JobStatus, error) {
	if err := validateRequest(req, MaxJobItems); err != nil {
		return nil, err
	}
	hash, err := requestHash(req)
	if err != nil {
		return nil, err
	}

	idemKey := "jobs|" + req.IdempotencyKey
	rec, err := j.idem.Get(ctx, caller.DeviceID, idemKey)
	if err != nil {
		return nil, fmt.Errorf("read idempotency record: %w", err)
	}
	if rec != nil {
		if rec.RequestHash != hash {
			return nil, exceptions.NewConflictError("Idempotency-Key was already used with a different request")
		}
		var st JobStatus
		if err := json.Unmarshal(rec.Body, &st); err != nil {
			return nil, fmt.Errorf("decode stored response: %w", err)
		}
		return &st, nil
	}

	latest, err := j.taxonomy.LatestVersion(ctx)
	if err != nil {
		return nil, fmt.Errorf("read taxonomy version: %w", err)
	}
	if req.TaxonomyVersion != latest {
		return nil, exceptions.NewValidationError("taxonomy version mismatch",
			exceptions.InvalidParam{Name: "taxonomy_version", Reason: fmt.Sprintf("must be the current version %d", latest)})
	}

	jobID := j.newID()
	payload, err := json.Marshal(j.requestedEvent(jobID, req))
	if err != nil {
		return nil, fmt.Errorf("encode event: %w", err)
	}

	if err := j.store.Put(ctx, ports.ClassifyJobRecord{ID: jobID, DeviceID: caller.DeviceID, Status: JobQueued}, JobTTL); err != nil {
		return nil, fmt.Errorf("store job: %w", err)
	}
	err = j.uow.WithTransaction(func(f ports.RepositoryFactory) error {
		return f.Outbox().Create(ctx, &entities.OutboxEvent{
			ID:         uuidv7.New(),
			EventID:    j.newEventID(),
			Topic:      EventsExchange,
			RoutingKey: JobRequestedRoutingKey,
			Payload:    payload,
			Status:     enums.OutboxStatusPending,
			CreatedAt:  j.now(),
		})
	})
	if err != nil {
		delCtx, delCancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
		derr := j.store.Delete(delCtx, jobID)
		delCancel()
		if derr != nil {
			j.log.Error("could not remove job record after a failed announce", "job_id", jobID, "error", derr)
		}
		return nil, fmt.Errorf("announce job: %w", err)
	}

	st := &JobStatus{JobID: jobID, Status: JobQueued, Predictions: []Prediction{}}
	body, err := json.Marshal(st)
	if err != nil {
		return nil, fmt.Errorf("encode response: %w", err)
	}
	if err := j.idem.Put(ctx, caller.DeviceID, idemKey, ports.IdempotencyRecord{RequestHash: hash, Body: body}, IdempotencyTTL); err != nil {
		// The job is already queued; only replay protection is lost.
		j.log.Error("could not store idempotent response", "error", err)
	}
	return st, nil
}

// Get returns a job to the device that created it. A job that does not exist,
// has expired, or belongs to another device is the same NotFoundError, so a
// caller cannot probe for other devices' job ids.
func (j *Jobs) Get(ctx context.Context, caller Caller, jobID string) (*JobStatus, error) {
	if _, err := uuidv7.Parse(jobID); err != nil {
		return nil, exceptions.NewValidationError("invalid job id",
			exceptions.InvalidParam{Name: "job_id", Reason: "must be a UUID"})
	}
	rec, err := j.store.Get(ctx, jobID)
	if err != nil {
		return nil, fmt.Errorf("read job: %w", err)
	}
	if rec == nil || rec.DeviceID != caller.DeviceID {
		return nil, exceptions.NewNotFoundError("classify job", "no such job")
	}
	return &JobStatus{JobID: rec.ID, Status: rec.Status, Predictions: toPredictions(rec.Predictions)}, nil
}

// completedPayload is the protojson form of smartfinance.events.v1.ClassifyJobCompleted.
type completedPayload struct {
	JobID       string                `json:"jobId"`
	Predictions []completedPrediction `json:"predictions"`
}

type completedPrediction struct {
	ItemID        string  `json:"itemId"`
	CategoryID    string  `json:"categoryId"`
	Confidence    float64 `json:"confidence"`
	Level         string  `json:"level"`
	ModelID       string  `json:"modelId"`
	PromptVersion string  `json:"promptVersion"`
	Alternatives  []struct {
		CategoryID string  `json:"categoryId"`
		Confidence float64 `json:"confidence"`
	} `json:"alternatives"`
}

// HandleCompleted applies a classify.job.completed event: it stores the
// predictions on the job and marks it done. eventID is the CloudEvents id and
// makes the handler idempotent through processed_events. An event for a job
// that has expired is acknowledged, not retried. A payload that cannot be
// parsed returns an error so the message goes to retry and then the DLQ.
func (j *Jobs) HandleCompleted(ctx context.Context, eventID string, data []byte) error {
	if strings.TrimSpace(eventID) == "" {
		return fmt.Errorf("decode %s: missing eventID", JobCompletedRoutingKey)
	}
	var ev completedPayload
	if err := json.Unmarshal(data, &ev); err != nil {
		return fmt.Errorf("decode %s: %w", JobCompletedRoutingKey, err)
	}
	if ev.JobID == "" {
		return fmt.Errorf("decode %s: missing jobId", JobCompletedRoutingKey)
	}

	return j.uow.WithTransaction(func(f ports.RepositoryFactory) error {
		seen, err := f.ProcessedEvents().Exists(ctx, eventID, ResultsConsumer)
		if err != nil {
			return fmt.Errorf("check processed event: %w", err)
		}
		if seen {
			return nil
		}

		rec, err := j.store.Get(ctx, ev.JobID)
		if err != nil {
			return fmt.Errorf("read job: %w", err)
		}
		if rec == nil {
			j.log.Warn("result for an unknown or expired job; dropping", "job_id", ev.JobID, "event_id", eventID)
		} else {
			rec.Status = JobDone
			rec.Predictions = fromEvent(ev.Predictions)
			if err := j.store.Put(ctx, *rec, JobTTL); err != nil {
				return fmt.Errorf("store results: %w", err)
			}
		}
		if err := f.ProcessedEvents().Record(ctx, eventID, ResultsConsumer); err != nil {
			return fmt.Errorf("record processed event: %w", err)
		}
		return nil
	})
}

// requestedEvent is the protojson form of
// smartfinance.events.v1.ClassifyJobRequested. Items are scrubbed again here
// (FR-020) and carry no user or device id (INV-2).
func (j *Jobs) requestedEvent(jobID string, req Request) map[string]any {
	items := make([]map[string]any, len(req.Items))
	for i, it := range req.Items {
		items[i] = map[string]any{
			"itemId":          it.ItemID,
			"merchantText":    j.scrub.Scrub(it.MerchantText),
			"direction":       protoDirection(it.Direction),
			"amountBucket":    it.AmountBucket,
			"bankId":          it.BankID,
			"transactionType": protoTxnType(it.TxnType),
			"locale":          protoLocale(it.Locale),
		}
	}
	return map[string]any{
		"jobId":           jobID,
		"items":           items,
		"taxonomyVersion": req.TaxonomyVersion,
		"allowLlm":        false,
	}
}

func protoDirection(d string) string {
	if d == "credit" {
		return "DIRECTION_CREDIT"
	}
	return "DIRECTION_DEBIT"
}

func protoTxnType(t string) string {
	switch t {
	case "purchase":
		return "TRANSACTION_TYPE_PURCHASE"
	case "transfer_in", "transfer_out":
		return "TRANSACTION_TYPE_TRANSFER"
	case "atm":
		return "TRANSACTION_TYPE_ATM_WITHDRAWAL"
	case "fee":
		return "TRANSACTION_TYPE_FEE"
	case "salary":
		return "TRANSACTION_TYPE_SALARY"
	default:
		return "TRANSACTION_TYPE_OTHER"
	}
}

func protoLocale(l string) string {
	if localeOrDefault(l) == "en" {
		return "en-US"
	}
	return "fa-IR"
}

// fromEvent converts the worker's predictions to the stored form. Unknown
// levels become "none" and a "none" prediction carries no category.
func fromEvent(in []completedPrediction) []ports.ClassifyPrediction {
	out := make([]ports.ClassifyPrediction, 0, len(in))
	for _, p := range in {
		level := strings.ToLower(strings.TrimPrefix(p.Level, "LEVEL_"))
		if !validLevels[level] {
			level = levelNone
		}
		pred := ports.ClassifyPrediction{
			ItemID:             p.ItemID,
			ConfidencePermille: unitToPermille(p.Confidence),
			Level:              level,
			ModelID:            p.ModelID,
			PromptVersion:      p.PromptVersion,
		}
		if level == levelNone {
			pred.ConfidencePermille = 0
		} else if p.CategoryID != "" {
			c := p.CategoryID
			pred.CategoryID = &c
		}
		for _, a := range p.Alternatives {
			if len(pred.Alternatives) == 3 {
				break
			}
			pred.Alternatives = append(pred.Alternatives, ports.ClassifyAlternative{CategoryID: a.CategoryID, ConfidencePermille: unitToPermille(a.Confidence)})
		}
		out = append(out, pred)
	}
	return out
}

// toPredictions converts stored predictions to the API form.
func toPredictions(in []ports.ClassifyPrediction) []Prediction {
	out := make([]Prediction, 0, len(in))
	for _, p := range in {
		pred := Prediction{
			ItemID:        p.ItemID,
			CategoryID:    p.CategoryID,
			Confidence:    permilleToUnit(p.ConfidencePermille),
			Level:         p.Level,
			ModelID:       p.ModelID,
			PromptVersion: p.PromptVersion,
		}
		for _, a := range p.Alternatives {
			pred.Alternatives = append(pred.Alternatives, Alternative{CategoryID: a.CategoryID, Confidence: permilleToUnit(a.ConfidencePermille)})
		}
		out = append(out, pred)
	}
	return out
}

// unitToPermille converts a 0..1 confidence to 0..1000, rounded and clamped.
func unitToPermille(v float64) int {
	if math.IsNaN(v) || v <= 0 {
		return 0
	}
	if v >= 1 {
		return 1000
	}
	return int(math.Round(v * 1000))
}
