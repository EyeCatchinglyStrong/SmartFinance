package rabbitmq

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"
)

type fakeInspector struct {
	mu     sync.Mutex
	counts map[string]int
	errs   map[string]error
	asked  []string
}

func (f *fakeInspector) MessageCount(_ context.Context, queue string) (int, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.asked = append(f.asked, queue)
	if err := f.errs[queue]; err != nil {
		return 0, err
	}
	return f.counts[queue], nil
}

type recorder struct {
	mu   sync.Mutex
	last map[string]int
	n    int
}

func newRecorder() *recorder { return &recorder{last: map[string]int{}} }

func (r *recorder) report(queue string, depth int) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.last[queue] = depth
	r.n++
}

func (r *recorder) get(queue string) (int, bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	v, ok := r.last[queue]
	return v, ok
}

func TestDLQQueuesListsOneDeadLetterQueuePerMainQueue(t *testing.T) {
	got := DLQQueues()
	if len(got) != len(Queues()) {
		t.Fatalf("DLQQueues = %v, want one per main queue", got)
	}
	for i, q := range Queues() {
		if got[i] != DLQName(q.Name) {
			t.Errorf("DLQQueues[%d] = %q, want %q", i, got[i], DLQName(q.Name))
		}
	}
}

func TestDLQDepthReporterPollReportsEveryQueue(t *testing.T) {
	insp := &fakeInspector{counts: map[string]int{"a.dlq": 3, "b.dlq": 0}}
	rec := newRecorder()
	r := NewDLQDepthReporter(insp, []string{"a.dlq", "b.dlq"}, rec.report, time.Minute, nil)

	r.Poll(context.Background())

	if v, ok := rec.get("a.dlq"); !ok || v != 3 {
		t.Errorf("a.dlq = %d (reported %v), want 3", v, ok)
	}
	if v, ok := rec.get("b.dlq"); !ok || v != 0 {
		t.Errorf("b.dlq = %d (reported %v), want 0 reported", v, ok)
	}
}

func TestDLQDepthReporterMissingQueueCountsAsEmpty(t *testing.T) {
	insp := &fakeInspector{errs: map[string]error{"a.dlq": ErrNoSuchQueue}}
	rec := newRecorder()
	NewDLQDepthReporter(insp, []string{"a.dlq"}, rec.report, time.Minute, nil).Poll(context.Background())
	if v, ok := rec.get("a.dlq"); !ok || v != 0 {
		t.Errorf("a.dlq = %d (reported %v): a queue nobody declared yet holds nothing", v, ok)
	}
}

func TestDLQDepthReporterKeepsLastValueWhenBrokerFails(t *testing.T) {
	insp := &fakeInspector{counts: map[string]int{"a.dlq": 7}}
	rec := newRecorder()
	r := NewDLQDepthReporter(insp, []string{"a.dlq"}, rec.report, time.Minute, nil)
	r.Poll(context.Background())

	insp.mu.Lock()
	insp.errs = map[string]error{"a.dlq": errors.New("connection refused")}
	insp.mu.Unlock()
	r.Poll(context.Background())

	if v, _ := rec.get("a.dlq"); v != 7 {
		t.Errorf("a.dlq = %d, want the last known 7: an outage must not look like an empty queue", v)
	}
}

func TestDLQDepthReporterOneBadQueueDoesNotSkipTheRest(t *testing.T) {
	insp := &fakeInspector{counts: map[string]int{"b.dlq": 2}, errs: map[string]error{"a.dlq": errors.New("boom")}}
	rec := newRecorder()
	NewDLQDepthReporter(insp, []string{"a.dlq", "b.dlq"}, rec.report, time.Minute, nil).Poll(context.Background())
	if v, ok := rec.get("b.dlq"); !ok || v != 2 {
		t.Errorf("b.dlq = %d (reported %v), want 2", v, ok)
	}
}

func TestDLQDepthReporterRunPollsAtOnceThenOnEveryTickAndStops(t *testing.T) {
	insp := &fakeInspector{counts: map[string]int{"a.dlq": 1}}
	rec := newRecorder()
	r := NewDLQDepthReporter(insp, []string{"a.dlq"}, rec.report, 10*time.Millisecond, nil)

	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() { done <- r.Run(ctx) }()

	deadline := time.After(2 * time.Second)
	for {
		rec.mu.Lock()
		n := rec.n
		rec.mu.Unlock()
		if n >= 3 {
			break
		}
		select {
		case <-deadline:
			t.Fatalf("only %d polls in 2 s", n)
		case <-time.After(5 * time.Millisecond):
		}
	}
	cancel()
	select {
	case err := <-done:
		if err != nil {
			t.Errorf("Run = %v, want nil on cancel", err)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("Run did not stop after cancel")
	}
}
