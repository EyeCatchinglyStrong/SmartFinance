package classify

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

var errCircuitOpen = errors.New("ai circuit breaker is open")

// fakeAI answers from a map and records what it was asked.
type fakeAI struct {
	calls   int
	gotItem []ports.ClassifyItem
	gotVer  int
	answer  []ports.ClassifyPrediction
	err     error

	hadDeadline bool
}

func (f *fakeAI) Classify(ctx context.Context, ver int, items []ports.ClassifyItem) ([]ports.ClassifyPrediction, error) {
	f.calls++
	f.gotVer, f.gotItem = ver, items
	_, f.hadDeadline = ctx.Deadline()
	return f.answer, f.err
}

// fakeScrub masks digits so tests can see that scrubbing happened.
type fakeScrub struct{}

func (fakeScrub) Scrub(s string) string {
	return strings.Map(func(r rune) rune {
		if r >= '0' && r <= '9' {
			return '#'
		}
		return r
	}, s)
}

type fakeQuota struct {
	used     map[string]int
	consumed int
	released int
	err      error
}

func newQuota() *fakeQuota { return &fakeQuota{used: map[string]int{}} }

func (q *fakeQuota) Consume(_ context.Context, subject, day string, n, limit int) (int, bool, error) {
	if q.err != nil {
		return 0, false, q.err
	}
	k := subject + "|" + day
	if q.used[k]+n > limit {
		return limit - q.used[k], false, nil
	}
	q.used[k] += n
	q.consumed += n
	return limit - q.used[k], true, nil
}

func (q *fakeQuota) Release(_ context.Context, subject, day string, n int) error {
	q.used[subject+"|"+day] -= n
	q.released += n
	return nil
}

type fakeIdem struct {
	recs   map[string]ports.IdempotencyRecord
	locks  map[string]string
	puts   int
	putErr error
}

func newIdem() *fakeIdem {
	return &fakeIdem{recs: map[string]ports.IdempotencyRecord{}, locks: map[string]string{}}
}

func (f *fakeIdem) Acquire(_ context.Context, subject, key string, _ time.Duration) (*ports.IdempotencyRecord, string, error) {
	k := subject + "|" + key
	if r, ok := f.recs[k]; ok {
		return &r, "", nil
	}
	if f.locks[k] != "" {
		return nil, "", nil
	}
	f.locks[k] = "token"
	return nil, "token", nil
}

func (f *fakeIdem) Complete(_ context.Context, subject, key string, rec ports.IdempotencyRecord, _ time.Duration) error {
	if f.putErr != nil {
		return f.putErr
	}
	f.puts++
	f.recs[subject+"|"+key] = rec
	delete(f.locks, subject+"|"+key)
	return nil
}

func (f *fakeIdem) Release(_ context.Context, subject, key, token string) error {
	if f.locks[subject+"|"+key] == token {
		delete(f.locks, subject+"|"+key)
	}
	return nil
}

type fakeTax int

func (f fakeTax) LatestVersion(context.Context) (int, error) { return int(f), nil }

type rig struct {
	uc    *UseCase
	ai    *fakeAI
	quota *fakeQuota
	idem  *fakeIdem
}

func newRig() *rig {
	r := &rig{ai: &fakeAI{}, quota: newQuota(), idem: newIdem()}
	r.uc = New(r.ai, fakeScrub{}, r.quota, r.idem, fakeTax(1), nil)
	r.uc.now = func() time.Time { return time.Date(2026, 11, 13, 9, 0, 0, 0, time.UTC) }
	return r
}

func item(id string) Item {
	return Item{ItemID: id, MerchantText: "cafe 1234", MerchantKey: "cafe", Direction: "debit", AmountBucket: 5, TxnType: "purchase"}
}

func request(key string, ids ...string) Request {
	req := Request{TaxonomyVersion: 1, IdempotencyKey: key}
	for _, id := range ids {
		req.Items = append(req.Items, item(id))
	}
	return req
}

func str(s string) *string { return &s }

var device = Caller{DeviceID: "dev-1"}

func TestExecute_Success(t *testing.T) {
	r := newRig()
	r.ai.answer = []ports.ClassifyPrediction{{
		ItemID: "a1", CategoryID: str("food.cafe"), ConfidencePermille: 910, Level: "retrieval",
		ModelID: "m@1", PromptVersion: "",
		Alternatives: []ports.ClassifyAlternative{{CategoryID: "food.restaurant", ConfidencePermille: 60}},
	}}

	res, err := r.uc.Execute(context.Background(), device, request("k1", "a1"))
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	p := res.Response.Predictions[0]
	if p.ItemID != "a1" || *p.CategoryID != "food.cafe" || p.Confidence != 0.91 || p.Level != "retrieval" || p.ModelID != "m@1" || len(p.Alternatives) != 1 {
		t.Errorf("prediction = %+v", p)
	}
	if res.Degraded || res.Replayed || res.Remaining != UserDailyQuota-1 {
		t.Errorf("result flags = degraded %v replayed %v remaining %d", res.Degraded, res.Replayed, res.Remaining)
	}

	// The AI service gets scrubbed text, the default locale and the version.
	if r.ai.gotVer != 1 || len(r.ai.gotItem) != 1 {
		t.Fatalf("ai call = version %d items %d", r.ai.gotVer, len(r.ai.gotItem))
	}
	if got := r.ai.gotItem[0]; got.MerchantText != "cafe ####" || got.Locale != "fa" {
		t.Errorf("item sent to AI = %+v", got)
	}
	if r.idem.puts != 1 {
		t.Errorf("response should be stored once, stored %d", r.idem.puts)
	}
}

func TestExecute_AIUnavailableAnswersLevelNone(t *testing.T) {
	cases := map[string]func(*rig){
		"service error": func(r *rig) { r.ai.err = errors.New("unavailable") },
		"circuit open":  func(r *rig) { r.ai.err = errCircuitOpen },
		"timeout":       func(r *rig) { r.ai.err = context.DeadlineExceeded },
	}
	for name, set := range cases {
		t.Run(name, func(t *testing.T) {
			r := newRig()
			set(r)

			res, err := r.uc.Execute(context.Background(), device, request("k1", "a1", "a2"))
			if err != nil {
				t.Fatalf("Execute must not fail when AI is down: %v", err)
			}
			if !res.Degraded || len(res.Response.Predictions) != 2 {
				t.Fatalf("result = %+v", res)
			}
			for _, p := range res.Response.Predictions {
				if p.Level != "none" || p.CategoryID != nil || p.Confidence != 0 {
					t.Errorf("prediction = %+v, want level none", p)
				}
			}
			if r.quota.released != 2 || res.Remaining != UserDailyQuota {
				t.Errorf("quota should be given back: released %d remaining %d", r.quota.released, res.Remaining)
			}
			if r.idem.puts != 0 {
				t.Error("a degraded answer must not be stored, so a retry can succeed")
			}
		})
	}
}

// The client of the AI service bounds the call with CLASSIFY_TIMEOUT. A shorter limit here cut off
// every batch that needed the LLM for longer than 3 s, and lost the answers of the other levels too.
func TestExecute_LeavesTheTimeLimitToTheAIClient(t *testing.T) {
	r := newRig()

	if _, err := r.uc.Execute(context.Background(), device, request("k1", "a1")); err != nil {
		t.Fatalf("Execute: %v", err)
	}

	if r.ai.hadDeadline {
		t.Error("the use case set a deadline of its own")
	}
}

func TestExecute_IdempotentReplay(t *testing.T) {
	r := newRig()
	r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a1", CategoryID: str("food.cafe"), ConfidencePermille: 900, Level: "dictionary"}}

	first, err := r.uc.Execute(context.Background(), device, request("k1", "a1"))
	if err != nil {
		t.Fatal(err)
	}
	second, err := r.uc.Execute(context.Background(), device, request("k1", "a1"))
	if err != nil {
		t.Fatal(err)
	}
	if !second.Replayed || !bytes.Equal(first.Body, second.Body) {
		t.Errorf("replay must return the identical body:\n%s\n%s", first.Body, second.Body)
	}
	if r.ai.calls != 1 || r.quota.consumed != 1 {
		t.Errorf("replay must not call AI or use quota again: calls %d consumed %d", r.ai.calls, r.quota.consumed)
	}
}

func TestExecute_SameKeyDifferentRequestConflicts(t *testing.T) {
	r := newRig()
	r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a1", Level: "none"}}
	if _, err := r.uc.Execute(context.Background(), device, request("k1", "a1")); err != nil {
		t.Fatal(err)
	}

	_, err := r.uc.Execute(context.Background(), device, request("k1", "a1", "a2"))
	var c *exceptions.ConflictError
	if !errors.As(err, &c) {
		t.Fatalf("err = %v, want ConflictError", err)
	}
}

func TestExecute_KeysAreScopedToTheDevice(t *testing.T) {
	r := newRig()
	r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a1", Level: "none"}}
	if _, err := r.uc.Execute(context.Background(), Caller{DeviceID: "dev-1"}, request("k1", "a1")); err != nil {
		t.Fatal(err)
	}
	res, err := r.uc.Execute(context.Background(), Caller{DeviceID: "dev-2"}, request("k1", "a1"))
	if err != nil || res.Replayed {
		t.Fatalf("another device must not see the first device's response: %v %+v", err, res)
	}
}

func TestExecute_QuotaLimits(t *testing.T) {
	cases := []struct {
		name   string
		caller Caller
		used   int
		limit  int
	}{
		{"user", Caller{DeviceID: "dev-1"}, 290, UserDailyQuota},
		{"guest", Caller{DeviceID: "dev-1", Guest: true}, 140, GuestDailyQuota},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			r := newRig()
			r.quota.used["dev-1|2026-11-13"] = c.used
			ids := make([]string, 20)
			for i := range ids {
				ids[i] = fmt.Sprintf("i%02d", i)
			}

			_, err := r.uc.Execute(context.Background(), c.caller, request("k1", ids...))
			q, ok := IsQuotaExceeded(err)
			if !ok {
				t.Fatalf("err = %v, want QuotaExceededError", err)
			}
			if q.Limit != c.limit || q.Remaining != c.limit-c.used || q.RetryAfter <= 0 {
				t.Errorf("quota error = %+v", q)
			}
			if r.ai.calls != 0 || r.idem.puts != 0 {
				t.Error("AI must not be called when over quota")
			}
			if r.quota.used["dev-1|2026-11-13"] != c.used {
				t.Error("a refused request must not change the count")
			}
		})
	}
}

func TestExecute_QuotaDayIsTehranDay(t *testing.T) {
	r := newRig()
	// 20:45 UTC is 00:15 the next day in Tehran (UTC+3:30).
	r.uc.now = func() time.Time { return time.Date(2026, 11, 13, 20, 45, 0, 0, time.UTC) }
	r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a1", Level: "none"}}

	if _, err := r.uc.Execute(context.Background(), device, request("k1", "a1")); err != nil {
		t.Fatal(err)
	}
	if r.quota.used["dev-1|2026-11-14"] != 1 {
		t.Errorf("used = %v, want the count under Tehran's date 2026-11-14", r.quota.used)
	}
	if got := untilNextDay(r.uc.now()); got != 23*time.Hour+45*time.Minute {
		t.Errorf("untilNextDay = %v, want 23h45m", got)
	}
}

func TestExecute_TaxonomyMismatch(t *testing.T) {
	r := newRig()
	req := request("k1", "a1")
	req.TaxonomyVersion = 2

	_, err := r.uc.Execute(context.Background(), device, req)
	var v *exceptions.ValidationError
	if !errors.As(err, &v) || len(v.InvalidParams) != 1 || v.InvalidParams[0].Name != "taxonomy_version" {
		t.Fatalf("err = %v, want a taxonomy_version ValidationError", err)
	}
	if r.ai.calls != 0 || r.quota.consumed != 0 {
		t.Error("nothing may run for a mismatched taxonomy")
	}
}

func TestExecute_Validation(t *testing.T) {
	long := strings.Repeat("x", 129)
	mutate := func(f func(*Request)) Request { r := request("k1", "a1"); f(&r); return r }
	cases := []struct {
		name  string
		req   Request
		param string
	}{
		{"no key", mutate(func(r *Request) { r.IdempotencyKey = "" }), "Idempotency-Key"},
		{"long key", mutate(func(r *Request) { r.IdempotencyKey = strings.Repeat("k", 65) }), "Idempotency-Key"},
		{"no items", mutate(func(r *Request) { r.Items = nil }), "items"},
		{"too many items", request("k1", func() []string {
			ids := make([]string, 51)
			for i := range ids {
				ids[i] = fmt.Sprint(i)
			}
			return ids
		}()...), "items"},
		{"bad version", mutate(func(r *Request) { r.TaxonomyVersion = 0 }), "taxonomy_version"},
		{"empty item id", mutate(func(r *Request) { r.Items[0].ItemID = "" }), "items[0].item_id"},
		{"duplicate item id", request("k1", "a1", "a1"), "items[1].item_id"},
		{"empty text", mutate(func(r *Request) { r.Items[0].MerchantText = "" }), "items[0].merchant_text"},
		{"long text", mutate(func(r *Request) { r.Items[0].MerchantText = long }), "items[0].merchant_text"},
		{"empty key", mutate(func(r *Request) { r.Items[0].MerchantKey = "" }), "items[0].merchant_key"},
		{"bad direction", mutate(func(r *Request) { r.Items[0].Direction = "sideways" }), "items[0].direction"},
		{"bucket too big", mutate(func(r *Request) { r.Items[0].AmountBucket = 19 }), "items[0].amount_bucket"},
		{"negative bucket", mutate(func(r *Request) { r.Items[0].AmountBucket = -1 }), "items[0].amount_bucket"},
		{"bad type", mutate(func(r *Request) { r.Items[0].TxnType = "gift" }), "items[0].txn_type"},
		{"bad locale", mutate(func(r *Request) { r.Items[0].Locale = "de" }), "items[0].locale"},
		{"long bank", mutate(func(r *Request) { r.Items[0].BankID = strings.Repeat("b", 33) }), "items[0].bank_id"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			r := newRig()
			_, err := r.uc.Execute(context.Background(), device, c.req)
			var v *exceptions.ValidationError
			if !errors.As(err, &v) {
				t.Fatalf("err = %v, want ValidationError", err)
			}
			found := false
			for _, p := range v.InvalidParams {
				found = found || p.Name == c.param
			}
			if !found {
				t.Errorf("invalid params %v should include %q", v.InvalidParams, c.param)
			}
			if r.ai.calls+r.quota.consumed+r.idem.puts != 0 {
				t.Error("an invalid request must not touch AI, quota or idempotency")
			}
		})
	}
}

func TestExecute_NormalizesAIAnswer(t *testing.T) {
	r := newRig()
	r.ai.answer = []ports.ClassifyPrediction{
		{ItemID: "a1", CategoryID: str("food.cafe"), ConfidencePermille: 1700, Level: "llm", Alternatives: []ports.ClassifyAlternative{
			{CategoryID: "c1", ConfidencePermille: 100}, {CategoryID: "c2", ConfidencePermille: 100}, {CategoryID: "c3", ConfidencePermille: 100}, {CategoryID: "c4", ConfidencePermille: -2000},
		}},
		{ItemID: "a2", CategoryID: str("x"), ConfidencePermille: 900, Level: "magic"}, // unknown level
		// a3 is missing
		{ItemID: "zzz", CategoryID: str("x"), ConfidencePermille: 900, Level: "cache"},  // not requested
		{ItemID: "a1", CategoryID: str("dup"), ConfidencePermille: 100, Level: "cache"}, // duplicate: first wins
		{ItemID: "a4", CategoryID: str("x"), ConfidencePermille: 800, Level: "none"},
	}

	res, err := r.uc.Execute(context.Background(), device, request("k1", "a1", "a2", "a3", "a4"))
	if err != nil {
		t.Fatal(err)
	}
	ps := res.Response.Predictions
	if len(ps) != 4 {
		t.Fatalf("predictions = %d, want one per item", len(ps))
	}
	if ps[0].ItemID != "a1" || *ps[0].CategoryID != "food.cafe" || ps[0].Confidence != 1 || len(ps[0].Alternatives) != 3 {
		t.Errorf("a1 = %+v (confidence must be clamped, alternatives capped at 3, first answer wins)", ps[0])
	}
	for _, i := range []int{1, 2} {
		if ps[i].Level != "none" || ps[i].CategoryID != nil {
			t.Errorf("%s = %+v, want level none", ps[i].ItemID, ps[i])
		}
	}
	if ps[3].Level != "none" || ps[3].CategoryID != nil || ps[3].Confidence != 0 {
		t.Errorf("a4 = %+v: level none carries no category", ps[3])
	}
}

func TestExecute_StoreFailures(t *testing.T) {
	t.Run("storing the response fails: still answers", func(t *testing.T) {
		r := newRig()
		r.idem.putErr = errors.New("redis down")
		r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a1", Level: "none"}}
		if _, err := r.uc.Execute(context.Background(), device, request("k1", "a1")); err != nil {
			t.Errorf("err = %v, want nil", err)
		}
	})
	t.Run("quota store fails: error", func(t *testing.T) {
		r := newRig()
		r.quota.err = errors.New("redis down")
		if _, err := r.uc.Execute(context.Background(), device, request("k1", "a1")); err == nil {
			t.Error("want an error")
		}
		if r.ai.calls != 0 {
			t.Error("AI must not be called when the quota cannot be checked")
		}
	})
}

type fakeMetrics struct {
	levels  map[string]int
	latency []float64
}

func (m *fakeMetrics) IncClassifyPredictions(level string, n int) {
	if m.levels == nil {
		m.levels = map[string]int{}
	}
	m.levels[level] += n
}
func (m *fakeMetrics) ObserveClassifyLatency(s float64) { m.latency = append(m.latency, s) }

func TestMetricsCountPredictionsPerLevelAndLatency(t *testing.T) {
	r := newRig()
	m := &fakeMetrics{}
	r.uc.WithMetrics(m)
	cat := "food.groceries"
	r.ai.answer = []ports.ClassifyPrediction{
		{ItemID: "a", CategoryID: &cat, ConfidencePermille: 900, Level: "llm"},
		{ItemID: "b", Level: "none"},
	}
	if _, err := r.uc.Execute(context.Background(), device, request("k1", "a", "b")); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if m.levels["llm"] != 1 || m.levels["none"] != 1 || len(m.latency) != 1 {
		t.Errorf("levels = %v, latency = %v", m.levels, m.latency)
	}
}

func TestMetricsCountDegradedAnswersAsNone(t *testing.T) {
	r := newRig()
	m := &fakeMetrics{}
	r.uc.WithMetrics(m)
	r.ai.err = errCircuitOpen
	if _, err := r.uc.Execute(context.Background(), device, request("k1", "a", "b", "c")); err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if m.levels["none"] != 3 || len(m.latency) != 1 {
		t.Errorf("levels = %v, latency = %v", m.levels, m.latency)
	}
}

func TestMetricsIgnoreReplaysAndRejectedRequests(t *testing.T) {
	r := newRig()
	m := &fakeMetrics{}
	r.uc.WithMetrics(m)
	r.ai.answer = []ports.ClassifyPrediction{{ItemID: "a", Level: "none"}}
	rq := request("k1", "a")
	_, _ = r.uc.Execute(context.Background(), device, rq)
	_, _ = r.uc.Execute(context.Background(), device, rq)                  // replay
	_, _ = r.uc.Execute(context.Background(), device, Request{Items: nil}) // invalid
	if m.levels["none"] != 1 || len(m.latency) != 1 {
		t.Errorf("levels = %v, latency = %v: replays and rejected requests are not classifications", m.levels, m.latency)
	}
}
