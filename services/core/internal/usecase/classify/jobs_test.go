package classify

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// jobStore is an in-memory ports.ClassifyJobStore.
type jobStore struct {
	recs    map[string]ports.ClassifyJobRecord
	deleted []string
	ttls    []time.Duration
	putErr  error
}

func newJobStore() *jobStore { return &jobStore{recs: map[string]ports.ClassifyJobRecord{}} }

func (s *jobStore) Put(_ context.Context, rec ports.ClassifyJobRecord, ttl time.Duration) error {
	if s.putErr != nil {
		return s.putErr
	}
	s.recs[rec.ID] = rec
	s.ttls = append(s.ttls, ttl)
	return nil
}

func (s *jobStore) Get(_ context.Context, id string) (*ports.ClassifyJobRecord, error) {
	if r, ok := s.recs[id]; ok {
		return &r, nil
	}
	return nil, nil
}

func (s *jobStore) Delete(_ context.Context, id string) error {
	s.deleted = append(s.deleted, id)
	delete(s.recs, id)
	return nil
}

// txStore records what the use case wrote inside the transaction.
type txStore struct {
	outbox     []*entities.OutboxEvent
	processed  map[string]bool // eventID|consumer
	failOutbox error
	failRecord error
	txRuns     int
}

type txOutbox struct {
	postgres.OutboxRepository
	s *txStore
}

func (o txOutbox) Create(_ context.Context, e *entities.OutboxEvent) error {
	if o.s.failOutbox != nil {
		return o.s.failOutbox
	}
	o.s.outbox = append(o.s.outbox, e)
	return nil
}

type txProcessed struct {
	postgres.ProcessedEventRepository
	s *txStore
}

func (p txProcessed) Exists(_ context.Context, eventID, consumer string) (bool, error) {
	return p.s.processed[eventID+"|"+consumer], nil
}

func (p txProcessed) Record(_ context.Context, eventID, consumer string) error {
	if p.s.failRecord != nil {
		return p.s.failRecord
	}
	p.s.processed[eventID+"|"+consumer] = true
	return nil
}

type txFactory struct {
	ports.RepositoryFactory
	s *txStore
}

func (f txFactory) Outbox() postgres.OutboxRepository { return txOutbox{s: f.s} }
func (f txFactory) ProcessedEvents() postgres.ProcessedEventRepository {
	return txProcessed{s: f.s}
}

// txUoW discards writes made before an error, like a rolled-back transaction.
type txUoW struct{ s *txStore }

func (u txUoW) Factory() ports.RepositoryFactory { return txFactory{s: u.s} }

func (u txUoW) WithIsolation(sql.IsolationLevel) ports.UnitOfWork { return u }

func (u txUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	u.s.txRuns++
	outbox := append([]*entities.OutboxEvent(nil), u.s.outbox...)
	processed := map[string]bool{}
	for k, v := range u.s.processed {
		processed[k] = v
	}
	if err := fn(txFactory{s: u.s}); err != nil {
		u.s.outbox, u.s.processed = outbox, processed
		return err
	}
	return nil
}

type jobRig struct {
	uc    *Jobs
	store *jobStore
	tx    *txStore
	idem  *fakeIdem
	ids   int
}

func newJobRig() *jobRig {
	r := &jobRig{store: newJobStore(), tx: &txStore{processed: map[string]bool{}}, idem: newIdem()}
	r.uc = NewJobs(txUoW{s: r.tx}, r.store, fakeScrub{}, r.idem, fakeTax(1), nil)
	r.uc.now = func() time.Time { return time.Date(2026, 11, 13, 9, 0, 0, 0, time.UTC) }
	r.uc.newID = func() string { r.ids++; return fmt.Sprintf("0193a1b2-c3d4-7e5f-8a9b-%012d", r.ids) }
	r.uc.newEventID = func() string { return fmt.Sprintf("evt-%d", r.ids) }
	return r
}

func TestCreateJob_QueuesRecordAndOutboxEvent(t *testing.T) {
	r := newJobRig()
	req := request("key-1", "a1", "a2")
	req.Items[0].MerchantText = "cafe 1234"

	st, err := r.uc.Create(context.Background(), device, req)
	if err != nil {
		t.Fatalf("Create: %v", err)
	}
	if st.Status != JobQueued || st.JobID == "" || len(st.Predictions) != 0 {
		t.Fatalf("status = %+v, want queued with no predictions", st)
	}

	rec, _ := r.store.Get(context.Background(), st.JobID)
	if rec == nil || rec.DeviceID != device.DeviceID || rec.Status != JobQueued {
		t.Fatalf("stored record = %+v", rec)
	}
	if r.store.ttls[0] != JobTTL {
		t.Errorf("ttl = %v, want %v", r.store.ttls[0], JobTTL)
	}

	if len(r.tx.outbox) != 1 {
		t.Fatalf("outbox events = %d, want 1", len(r.tx.outbox))
	}
	ev := r.tx.outbox[0]
	if ev.RoutingKey != JobRequestedRoutingKey || ev.Topic != EventsExchange || ev.EventID == "" {
		t.Errorf("event = %+v", ev)
	}
	var data struct {
		JobID           string `json:"jobId"`
		TaxonomyVersion int    `json:"taxonomyVersion"`
		Items           []struct {
			ItemID          string `json:"itemId"`
			MerchantText    string `json:"merchantText"`
			Direction       string `json:"direction"`
			TransactionType string `json:"transactionType"`
			Locale          string `json:"locale"`
		} `json:"items"`
	}
	if err := json.Unmarshal(ev.Payload, &data); err != nil {
		t.Fatalf("payload is not JSON: %v", err)
	}
	if data.JobID != st.JobID || data.TaxonomyVersion != 1 || len(data.Items) != 2 {
		t.Fatalf("payload = %s", ev.Payload)
	}
	got := data.Items[0]
	if got.MerchantText != "cafe ####" {
		t.Errorf("merchantText = %q, want the scrubbed text", got.MerchantText)
	}
	if got.Direction != "DIRECTION_DEBIT" || got.TransactionType != "TRANSACTION_TYPE_PURCHASE" || got.Locale != "fa-IR" {
		t.Errorf("item enums = %+v", got)
	}
}

func TestCreateJob_Validation(t *testing.T) {
	tooMany := request("k")
	for i := 0; i <= MaxJobItems; i++ {
		tooMany.Items = append(tooMany.Items, item(fmt.Sprintf("i%d", i)))
	}
	big := request("k")
	for i := 0; i < MaxJobItems; i++ {
		big.Items = append(big.Items, item(fmt.Sprintf("i%d", i)))
	}
	cases := []struct {
		name string
		req  Request
		ok   bool
	}{
		{"no items", request("k"), false},
		{"501 items", tooMany, false},
		{"500 items is the limit", big, true},
		{"missing key", request("", "a1"), false},
		{"duplicate item id", request("k", "a1", "a1"), false},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			r := newJobRig()
			_, err := r.uc.Create(context.Background(), device, tc.req)
			var ve *exceptions.ValidationError
			switch {
			case tc.ok && err != nil:
				t.Fatalf("unexpected error: %v", err)
			case !tc.ok && !errors.As(err, &ve):
				t.Fatalf("error = %v, want a ValidationError", err)
			}
			if !tc.ok && (len(r.tx.outbox) != 0 || len(r.store.recs) != 0) {
				t.Errorf("a rejected request must write nothing")
			}
		})
	}
}

func TestCreateJob_TaxonomyMismatch(t *testing.T) {
	r := newJobRig()
	req := request("k", "a1")
	req.TaxonomyVersion = 7

	_, err := r.uc.Create(context.Background(), device, req)

	var ve *exceptions.ValidationError
	if !errors.As(err, &ve) {
		t.Fatalf("error = %v, want a ValidationError", err)
	}
	if len(r.tx.outbox) != 0 || len(r.store.recs) != 0 {
		t.Errorf("a rejected request must write nothing")
	}
}

func TestCreateJob_ReplayReturnsSameJobWithoutSecondEvent(t *testing.T) {
	r := newJobRig()
	req := request("key-1", "a1")

	first, err := r.uc.Create(context.Background(), device, req)
	if err != nil {
		t.Fatalf("first: %v", err)
	}
	second, err := r.uc.Create(context.Background(), device, req)
	if err != nil {
		t.Fatalf("replay: %v", err)
	}
	if second.JobID != first.JobID {
		t.Errorf("replay job = %s, want %s", second.JobID, first.JobID)
	}
	if len(r.tx.outbox) != 1 {
		t.Errorf("outbox events = %d, want 1", len(r.tx.outbox))
	}
}

func TestCreateJob_SameKeyDifferentRequestConflicts(t *testing.T) {
	r := newJobRig()
	if _, err := r.uc.Create(context.Background(), device, request("key-1", "a1")); err != nil {
		t.Fatal(err)
	}

	_, err := r.uc.Create(context.Background(), device, request("key-1", "a1", "a2"))

	var ce *exceptions.ConflictError
	if !errors.As(err, &ce) {
		t.Fatalf("error = %v, want a ConflictError", err)
	}
}

func TestCreateJob_OutboxFailureRemovesJobRecord(t *testing.T) {
	r := newJobRig()
	r.tx.failOutbox = errors.New("db down")

	_, err := r.uc.Create(context.Background(), device, request("key-1", "a1"))

	if err == nil {
		t.Fatal("want an error")
	}
	if len(r.store.recs) != 0 || len(r.store.deleted) != 1 {
		t.Errorf("job record must be removed: recs=%d deleted=%v", len(r.store.recs), r.store.deleted)
	}
	// A retry with the same key must be able to succeed.
	r.tx.failOutbox = nil
	if _, err := r.uc.Create(context.Background(), device, request("key-1", "a1")); err != nil {
		t.Fatalf("retry: %v", err)
	}
}

func TestCreateJob_StoreFailureWritesNoEvent(t *testing.T) {
	r := newJobRig()
	r.store.putErr = errors.New("redis down")

	_, err := r.uc.Create(context.Background(), device, request("key-1", "a1"))

	if err == nil {
		t.Fatal("want an error")
	}
	if len(r.tx.outbox) != 0 {
		t.Errorf("no event may be written when the job record failed")
	}
}

func TestGetJob_OnlyTheCreatingDeviceCanRead(t *testing.T) {
	r := newJobRig()
	st, err := r.uc.Create(context.Background(), device, request("key-1", "a1"))
	if err != nil {
		t.Fatal(err)
	}

	got, err := r.uc.Get(context.Background(), device, st.JobID)
	if err != nil || got.Status != JobQueued {
		t.Fatalf("owner Get = %+v, %v", got, err)
	}

	for name, tc := range map[string]struct {
		caller Caller
		id     string
	}{
		"other device": {Caller{DeviceID: "dev-2"}, st.JobID},
		"unknown job":  {device, "0193a1b2-c3d4-7e5f-8a9b-ffffffffffff"},
	} {
		_, err := r.uc.Get(context.Background(), tc.caller, tc.id)
		var nf *exceptions.NotFoundError
		if !errors.As(err, &nf) {
			t.Errorf("%s: error = %v, want a NotFoundError (never reveal that the job exists)", name, err)
		}
	}

	_, err = r.uc.Get(context.Background(), device, "not-a-uuid")
	var ve *exceptions.ValidationError
	if !errors.As(err, &ve) {
		t.Errorf("bad id: error = %v, want a ValidationError", err)
	}
}

func completedEvent(jobID string) []byte {
	return []byte(fmt.Sprintf(`{"jobId":%q,"predictions":[
		{"itemId":"a1","categoryId":"food.cafe","confidence":0.91,"level":"LEVEL_RETRIEVAL","modelId":"m@1",
		 "alternatives":[{"categoryId":"food.groceries","confidence":0.06}]},
		{"itemId":"a2","level":"LEVEL_NONE"}]}`, jobID))
}

func TestHandleCompleted_StoresResultsAndIsIdempotent(t *testing.T) {
	r := newJobRig()
	st, _ := r.uc.Create(context.Background(), device, request("key-1", "a1", "a2"))

	if err := r.uc.HandleCompleted(context.Background(), "evt-9", completedEvent(st.JobID)); err != nil {
		t.Fatalf("HandleCompleted: %v", err)
	}
	got, err := r.uc.Get(context.Background(), device, st.JobID)
	if err != nil {
		t.Fatal(err)
	}
	if got.Status != JobDone || len(got.Predictions) != 2 {
		t.Fatalf("job = %+v, want done with 2 predictions", got)
	}
	p := got.Predictions[0]
	if p.ItemID != "a1" || p.Level != "retrieval" || p.Confidence != 0.91 || p.CategoryID == nil || *p.CategoryID != "food.cafe" {
		t.Errorf("prediction 0 = %+v", p)
	}
	if len(p.Alternatives) != 1 || p.Alternatives[0].CategoryID != "food.groceries" {
		t.Errorf("alternatives = %+v", p.Alternatives)
	}
	if n := got.Predictions[1]; n.Level != "none" || n.CategoryID != nil || n.Confidence != 0 {
		t.Errorf("prediction 1 = %+v, want level none with no category", n)
	}
	last := r.store.ttls[len(r.store.ttls)-1]
	if last != JobTTL {
		t.Errorf("result ttl = %v, want %v", last, JobTTL)
	}

	// The same event delivered again changes nothing.
	puts := len(r.store.ttls)
	if err := r.uc.HandleCompleted(context.Background(), "evt-9", completedEvent(st.JobID)); err != nil {
		t.Fatalf("redelivery: %v", err)
	}
	if len(r.store.ttls) != puts {
		t.Errorf("a redelivered event must not write the job again")
	}
}

func TestHandleCompleted_UnknownJobIsAcknowledged(t *testing.T) {
	r := newJobRig()

	err := r.uc.HandleCompleted(context.Background(), "evt-1", completedEvent("0193a1b2-c3d4-7e5f-8a9b-ffffffffffff"))

	if err != nil {
		t.Fatalf("an expired job must not make the message retry forever: %v", err)
	}
	if !r.tx.processed["evt-1|"+ResultsConsumer] {
		t.Errorf("the event must still be recorded as processed")
	}
}

func TestHandleCompleted_MalformedPayloadFails(t *testing.T) {
	r := newJobRig()

	err := r.uc.HandleCompleted(context.Background(), "evt-1", []byte(`{"jobId":`))

	if err == nil {
		t.Fatal("want an error so the message goes to retry and then the DLQ")
	}
	if r.tx.processed["evt-1|"+ResultsConsumer] {
		t.Errorf("a failed event must not be recorded as processed")
	}
}

func TestHandleCompleted_EmptyEventIDFails(t *testing.T) {
	r := newJobRig()

	for _, id := range []string{"", "   "} {
		if err := r.uc.HandleCompleted(context.Background(), id, completedEvent("0193a1b2-c3d4-7e5f-8a9b-ffffffffffff")); err == nil {
			t.Fatalf("HandleCompleted(%q): expected error for empty eventID, got nil", id)
		}
	}
}

func TestIdempotencyKeys_NamespacedPerEndpoint(t *testing.T) {
	sharedIdem := newIdem()
	cRig := newRig()
	cRig.idem = sharedIdem
	cRig.uc = New(cRig.ai, fakeScrub{}, cRig.quota, sharedIdem, fakeTax(1), nil)

	fbRig := newFBRig()
	fbRig.idem = sharedIdem
	fbRig.uc = NewFeedback(txUoW{s: fbRig.tx}, fakeHasher{}, fakeScrub{}, fbRig.quota, sharedIdem, fakeTax(1), fakeCategories{"food.groceries": true, "food.cafe": true}, nil)

	jRig := newJobRig()
	jRig.idem = sharedIdem
	jRig.uc = NewJobs(txUoW{s: jRig.tx}, jRig.store, fakeScrub{}, sharedIdem, fakeTax(1), nil)

	const sharedKey = "same-idem-key-across-endpoints"
	if _, err := cRig.uc.Execute(context.Background(), device, request(sharedKey, "a1")); err != nil {
		t.Fatalf("classify failed: %v", err)
	}
	if err := fbRig.uc.Submit(context.Background(), device, fbRequest(sharedKey)); err != nil {
		t.Fatalf("feedback with same key failed (collision!): %v", err)
	}
	if _, err := jRig.uc.Create(context.Background(), device, request(sharedKey, "a1")); err != nil {
		t.Fatalf("jobs.Create with same key failed (collision!): %v", err)
	}
}

type cancelOnClassifyAI struct {
	cancel context.CancelFunc
}

func (a cancelOnClassifyAI) Classify(ctx context.Context, _ int, _ []ports.ClassifyItem) ([]ports.ClassifyPrediction, error) {
	a.cancel()
	return nil, context.Canceled
}

type ctxCheckQuota struct {
	*fakeQuota
	releasedWithActiveCtx bool
}

func (q *ctxCheckQuota) Release(ctx context.Context, subject, day string, n int) error {
	if ctx.Err() == nil {
		q.releasedWithActiveCtx = true
	}
	return q.fakeQuota.Release(ctx, subject, day, n)
}

type ctxCheckJobStore struct {
	*jobStore
	deletedWithActiveCtx bool
}

func (s *ctxCheckJobStore) Delete(ctx context.Context, id string) error {
	if ctx.Err() == nil {
		s.deletedWithActiveCtx = true
	}
	return s.jobStore.Delete(ctx, id)
}

func TestCompensations_UseWithoutCancelOnCanceledRequest(t *testing.T) {
	t.Run("Classify quota.Release uses non-canceled context", func(t *testing.T) {
		r := newRig()
		q := &ctxCheckQuota{fakeQuota: newQuota()}
		ctx, cancel := context.WithCancel(context.Background())
		r.uc = New(cancelOnClassifyAI{cancel: cancel}, fakeScrub{}, q, r.idem, fakeTax(1), nil)

		_, err := r.uc.Execute(ctx, device, request("k-cancel-1", "a1"))
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if !q.releasedWithActiveCtx {
			t.Errorf("quota.Release received canceled context; want context.WithoutCancel")
		}
	})

	t.Run("Jobs store.Delete uses non-canceled context", func(t *testing.T) {
		r := newJobRig()
		s := &ctxCheckJobStore{jobStore: newJobStore()}
		r.tx.failOutbox = errors.New("db down")
		ctx, cancel := context.WithCancel(context.Background())
		cancel()

		r.uc = NewJobs(txUoW{s: r.tx}, s, fakeScrub{}, r.idem, fakeTax(1), nil)
		_, err := r.uc.Create(ctx, device, request("k-cancel-2", "a1"))
		if err == nil {
			t.Fatal("expected error from failed outbox")
		}
		if !s.deletedWithActiveCtx {
			t.Errorf("store.Delete received canceled context; want context.WithoutCancel")
		}
	})
}
