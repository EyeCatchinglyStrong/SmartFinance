package rabbitmq

import (
	"reflect"
	"testing"
	"time"
)

func TestDefaultTopologyShape(t *testing.T) {
	t.Parallel()

	topo := DefaultTopology()
	if topo.Exchange != "sf.events" {
		t.Errorf("exchange = %q", topo.Exchange)
	}
	// Per main queue: itself, one retry queue per delay, one dead-letter queue.
	want := len(Queues()) * (1 + len(RetryDelays) + 1)
	if len(topo.Queues) != want {
		t.Errorf("queues = %d, want %d", len(topo.Queues), want)
	}

	seen := map[string]bool{}
	for _, q := range topo.Queues {
		if seen[q.Name] {
			t.Errorf("queue %q declared twice", q.Name)
		}
		seen[q.Name] = true
		if !q.Durable {
			t.Errorf("queue %q must be durable", q.Name)
		}
	}
}

func TestMainQueuesAreBoundAndRetryQueuesAreNot(t *testing.T) {
	t.Parallel()

	byName := map[string]QueueDeclaration{}
	for _, q := range DefaultTopology().Queues {
		byName[q.Name] = q
	}

	cases := map[string]string{
		"ai.classify.jobs":        "classify.job.requested",
		"ai.feedback":             "feedback.submitted",
		"ai.user_deleted":         "user.deleted",
		"core.classify.results":   "classify.job.completed",
		"core.dictionary.updated": "dictionary.updated",
		"core.template.proposed":  "template.proposed",
	}
	for queue, key := range cases {
		q, ok := byName[queue]
		if !ok {
			t.Errorf("missing queue %q", queue)
			continue
		}
		if !reflect.DeepEqual(q.BindingKeys, []string{key}) {
			t.Errorf("%s bindings = %v, want [%s]", queue, q.BindingKeys, key)
		}
		for _, name := range []string{RetryQueueName(queue, 10*time.Second), RetryQueueName(queue, time.Minute), RetryQueueName(queue, 10*time.Minute), DLQName(queue)} {
			if len(byName[name].BindingKeys) != 0 {
				t.Errorf("%s must not be bound to the exchange", name)
			}
		}
	}
}

func TestRetryQueuesDeadLetterBackToTheMainQueue(t *testing.T) {
	t.Parallel()

	byName := map[string]QueueDeclaration{}
	for _, q := range DefaultTopology().Queues {
		byName[q.Name] = q
	}

	wantTTL := map[string]int64{
		"ai.feedback.retry.10s": 10_000,
		"ai.feedback.retry.1m":  60_000,
		"ai.feedback.retry.10m": 600_000,
	}
	for name, ttl := range wantTTL {
		q, ok := byName[name]
		if !ok {
			t.Errorf("missing retry queue %q", name)
			continue
		}
		if q.Arguments["x-message-ttl"] != ttl {
			t.Errorf("%s ttl = %v, want %d", name, q.Arguments["x-message-ttl"], ttl)
		}
		if q.Arguments["x-dead-letter-exchange"] != "" || q.Arguments["x-dead-letter-routing-key"] != "ai.feedback" {
			t.Errorf("%s dead-letters to %v/%v, want default exchange and ai.feedback",
				name, q.Arguments["x-dead-letter-exchange"], q.Arguments["x-dead-letter-routing-key"])
		}
	}
	if _, ok := byName["ai.feedback.dlq"]; !ok {
		t.Error("missing dead-letter queue ai.feedback.dlq")
	}
	if len(byName["ai.feedback.dlq"].Arguments) != 0 {
		t.Error("a dead-letter queue must not dead-letter further")
	}
}

func TestNextQueue(t *testing.T) {
	t.Parallel()

	cases := []struct {
		attempt  int
		wantName string
		wantDead bool
	}{
		{0, "ai.feedback.retry.10s", false},
		{1, "ai.feedback.retry.10s", false},
		{2, "ai.feedback.retry.1m", false},
		{3, "ai.feedback.retry.10m", false},
		{4, "ai.feedback.retry.10m", false},
		{5, "ai.feedback.dlq", true},
		{9, "ai.feedback.dlq", true},
	}
	for _, tc := range cases {
		name, dead := NextQueue("ai.feedback", tc.attempt)
		if name != tc.wantName || dead != tc.wantDead {
			t.Errorf("NextQueue(attempt %d) = %q, %v; want %q, %v", tc.attempt, name, dead, tc.wantName, tc.wantDead)
		}
	}
}

func TestRetryQueueNameFormatsDelays(t *testing.T) {
	t.Parallel()

	if got := RetryQueueName("q", 10*time.Second); got != "q.retry.10s" {
		t.Errorf("got %q", got)
	}
	if got := RetryQueueName("q", time.Minute); got != "q.retry.1m" {
		t.Errorf("got %q", got)
	}
	if got := RetryQueueName("q", 10*time.Minute); got != "q.retry.10m" {
		t.Errorf("got %q", got)
	}
}
