package classify

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
)

// fakeHasher is a stand-in for HMAC: it prefixes the id so tests can see which
// identifier was hashed without a real key.
type fakeHasher struct{}

func (fakeHasher) Sum(id string) []byte { return []byte("h(" + id + ")") }

// fakeCategories knows a fixed set of taxonomy ids.
type fakeCategories map[string]bool

func (c fakeCategories) Exists(_ context.Context, version int, id string) (bool, error) {
	return version == 1 && c[id], nil
}

type fbRig struct {
	uc    *Feedback
	tx    *txStore
	quota *fakeQuota
	idem  *fakeIdem
}

func newFBRig() *fbRig {
	r := &fbRig{tx: &txStore{processed: map[string]bool{}}, quota: newQuota(), idem: newIdem()}
	cats := fakeCategories{"food.groceries": true, "food.cafe": true}
	r.uc = NewFeedback(txUoW{s: r.tx}, fakeHasher{}, fakeScrub{}, r.quota, r.idem, fakeTax(1), cats, nil)
	r.uc.now = func() time.Time { return time.Date(2026, 11, 13, 9, 0, 0, 0, time.UTC) }
	r.uc.newEventID = func() string { return "evt-fb-1" }
	return r
}

func fbRequest(key string) FeedbackRequest {
	from := "food.groceries"
	return FeedbackRequest{
		MerchantText: "cafe venus 1234", MerchantKey: "cafe venus",
		FromCategoryID: &from, ToCategoryID: "food.cafe",
		FromLevel: "llm", ModelRef: "model/classify.v3", TaxonomyVersion: 1,
		IdempotencyKey: key,
	}
}

func TestFeedback_EmitsAnonymousEvent(t *testing.T) {
	r := newFBRig()

	if err := r.uc.Submit(context.Background(), Caller{DeviceID: "dev-1", UserID: "user-1"}, fbRequest("k1")); err != nil {
		t.Fatalf("Submit: %v", err)
	}

	if len(r.tx.outbox) != 1 {
		t.Fatalf("outbox events = %d, want 1", len(r.tx.outbox))
	}
	ev := r.tx.outbox[0]
	if ev.RoutingKey != FeedbackSubmittedRoutingKey || ev.Topic != EventsExchange || ev.EventID != "evt-fb-1" {
		t.Errorf("event = %+v", ev)
	}
	var data struct {
		ContributorHMAC string `json:"contributorHmac"`
		MerchantKey     string `json:"merchantKey"`
		MerchantText    string `json:"merchantText"`
		FromCategoryID  string `json:"fromCategoryId"`
		ToCategoryID    string `json:"toCategoryId"`
		FromLevel       string `json:"fromLevel"`
		ModelRef        string `json:"modelRef"`
		TaxonomyVersion int    `json:"taxonomyVersion"`
	}
	if err := json.Unmarshal(ev.Payload, &data); err != nil {
		t.Fatalf("payload is not JSON: %v", err)
	}
	raw, err := base64.StdEncoding.DecodeString(data.ContributorHMAC)
	if err != nil || string(raw) != "h(user-1)" {
		t.Errorf("contributorHmac = %q (%v), want the hash of the user id", raw, err)
	}
	if data.MerchantText != "cafe venus ####" || data.MerchantKey != "cafe venus" {
		t.Errorf("merchant fields = %q / %q, want scrubbed text", data.MerchantText, data.MerchantKey)
	}
	if data.FromCategoryID != "food.groceries" || data.ToCategoryID != "food.cafe" || data.FromLevel != "llm" ||
		data.ModelRef != "model/classify.v3" || data.TaxonomyVersion != 1 {
		t.Errorf("payload = %s", ev.Payload)
	}
	// The raw ids must not appear anywhere in the event (anonymity, FR-023).
	for _, id := range []string{"user-1", "dev-1"} {
		if strings.Contains(string(ev.Payload), id) {
			t.Errorf("payload leaks %q: %s", id, ev.Payload)
		}
	}
}

func TestFeedback_ContributorIsUserThenDevice(t *testing.T) {
	r := newFBRig()
	if err := r.uc.Submit(context.Background(), Caller{DeviceID: "dev-9", Guest: true}, fbRequest("k1")); err != nil {
		t.Fatal(err)
	}
	var data struct {
		ContributorHMAC string `json:"contributorHmac"`
	}
	_ = json.Unmarshal(r.tx.outbox[0].Payload, &data)
	raw, _ := base64.StdEncoding.DecodeString(data.ContributorHMAC)
	if string(raw) != "h(dev-9)" {
		t.Errorf("a caller without a user id is identified by the device id; got %q", raw)
	}
}

func TestFeedback_NoFromCategoryIsAllowed(t *testing.T) {
	r := newFBRig()
	req := fbRequest("k1")
	req.FromCategoryID = nil

	if err := r.uc.Submit(context.Background(), device, req); err != nil {
		t.Fatalf("Submit: %v", err)
	}
	if len(r.tx.outbox) != 1 {
		t.Fatalf("want one event")
	}
}

func TestFeedback_Validation(t *testing.T) {
	long := strings.Repeat("a", 129)
	same := "food.cafe"
	unknown := "no.such"
	cases := map[string]func(*FeedbackRequest){
		"missing key":          func(r *FeedbackRequest) { r.IdempotencyKey = "" },
		"empty merchant text":  func(r *FeedbackRequest) { r.MerchantText = "" },
		"long merchant text":   func(r *FeedbackRequest) { r.MerchantText = long },
		"empty merchant key":   func(r *FeedbackRequest) { r.MerchantKey = "" },
		"long merchant key":    func(r *FeedbackRequest) { r.MerchantKey = long },
		"empty to category":    func(r *FeedbackRequest) { r.ToCategoryID = "" },
		"unknown to category":  func(r *FeedbackRequest) { r.ToCategoryID = unknown },
		"unknown from":         func(r *FeedbackRequest) { r.FromCategoryID = &unknown },
		"from equals to":       func(r *FeedbackRequest) { r.FromCategoryID = &same },
		"long model ref":       func(r *FeedbackRequest) { r.ModelRef = long },
		"taxonomy not current": func(r *FeedbackRequest) { r.TaxonomyVersion = 9 },
		"taxonomy zero":        func(r *FeedbackRequest) { r.TaxonomyVersion = 0 },
	}
	for name, mutate := range cases {
		t.Run(name, func(t *testing.T) {
			r := newFBRig()
			req := fbRequest("k1")
			mutate(&req)

			err := r.uc.Submit(context.Background(), device, req)

			var ve *exceptions.ValidationError
			if !errors.As(err, &ve) {
				t.Fatalf("error = %v, want a ValidationError", err)
			}
			if len(r.tx.outbox) != 0 || r.quota.consumed != 0 {
				t.Errorf("a rejected vote must write nothing and use no quota")
			}
		})
	}
}

func TestFeedback_RateLimitIs50PerDevicePerDay(t *testing.T) {
	r := newFBRig()
	for i := 0; i < FeedbackDailyLimit; i++ {
		if err := r.uc.Submit(context.Background(), device, fbRequest(fmt.Sprintf("k%d", i))); err != nil {
			t.Fatalf("vote %d: %v", i, err)
		}
	}

	err := r.uc.Submit(context.Background(), device, fbRequest("one-too-many"))

	q, ok := IsQuotaExceeded(err)
	if !ok || q.Limit != FeedbackDailyLimit || q.RetryAfter <= 0 {
		t.Fatalf("error = %v, want a quota error with the limit and a retry delay", err)
	}
	if len(r.tx.outbox) != FeedbackDailyLimit {
		t.Errorf("outbox events = %d, want %d", len(r.tx.outbox), FeedbackDailyLimit)
	}
	// Another device is not affected.
	if err := r.uc.Submit(context.Background(), Caller{DeviceID: "dev-2"}, fbRequest("k-other")); err != nil {
		t.Errorf("other device: %v", err)
	}
}

func TestFeedback_FeedbackQuotaIsSeparateFromClassifyQuota(t *testing.T) {
	r := newFBRig()
	if err := r.uc.Submit(context.Background(), device, fbRequest("k1")); err != nil {
		t.Fatal(err)
	}
	for subject := range r.quota.used {
		if !strings.HasPrefix(subject, "feedback|") {
			t.Errorf("quota subject %q would share a counter with classify; want a feedback| prefix", subject)
		}
	}
}

func TestFeedback_ReplayIsAcceptedWithoutSecondEventOrQuota(t *testing.T) {
	r := newFBRig()
	req := fbRequest("k1")
	if err := r.uc.Submit(context.Background(), device, req); err != nil {
		t.Fatal(err)
	}

	if err := r.uc.Submit(context.Background(), device, req); err != nil {
		t.Fatalf("replay: %v", err)
	}

	if len(r.tx.outbox) != 1 || r.quota.consumed != 1 {
		t.Errorf("events=%d quota=%d, want 1 and 1", len(r.tx.outbox), r.quota.consumed)
	}
}

func TestFeedback_SameKeyDifferentVoteConflicts(t *testing.T) {
	r := newFBRig()
	if err := r.uc.Submit(context.Background(), device, fbRequest("k1")); err != nil {
		t.Fatal(err)
	}
	other := fbRequest("k1")
	other.ToCategoryID = "food.groceries"
	from := "food.cafe"
	other.FromCategoryID = &from

	err := r.uc.Submit(context.Background(), device, other)

	var ce *exceptions.ConflictError
	if !errors.As(err, &ce) {
		t.Fatalf("error = %v, want a ConflictError", err)
	}
}

func TestFeedback_OutboxFailureGivesQuotaBack(t *testing.T) {
	r := newFBRig()
	r.tx.failOutbox = errors.New("db down")

	err := r.uc.Submit(context.Background(), device, fbRequest("k1"))

	if err == nil {
		t.Fatal("want an error")
	}
	if r.quota.released != 1 {
		t.Errorf("released = %d, want the quota given back", r.quota.released)
	}
	// A retry with the same key must work.
	r.tx.failOutbox = nil
	if err := r.uc.Submit(context.Background(), device, fbRequest("k1")); err != nil {
		t.Fatalf("retry: %v", err)
	}
}
