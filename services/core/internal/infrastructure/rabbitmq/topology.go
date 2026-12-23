// Package rabbitmq describes the broker topology and retry routing.
//
// This file is declarative: it lists exchanges, queues and bindings as plain
// data, so the layout is testable without a broker. The code that declares it
// on a connection is in declare.go, and the publisher and consumer are in
// publisher.go and consumer.go.
package rabbitmq

import (
	"fmt"
	"time"
)

const (
	// Exchange is the topic exchange all events go through.
	Exchange = "sf.events"
	// MaxAttempts is the number of failed deliveries after which a message goes
	// to the dead-letter queue.
	MaxAttempts = 5
)

// RetryDelays are the TTLs of the retry queues, shortest first.
var RetryDelays = []time.Duration{10 * time.Second, time.Minute, 10 * time.Minute}

// Queue is a main queue and the routing keys bound to it.
type Queue struct {
	Name        string
	RoutingKeys []string
}

// Queues returns the main queues (research R5, 007 contracts). The returned
// slice is a fresh copy.
func Queues() []Queue {
	return []Queue{
		{Name: "ai.classify.jobs", RoutingKeys: []string{"classify.job.requested"}},
		{Name: "ai.feedback", RoutingKeys: []string{"feedback.submitted"}},
		{Name: "ai.user_deleted", RoutingKeys: []string{"user.deleted"}},
		{Name: "core.classify.results", RoutingKeys: []string{"classify.job.completed"}},
		{Name: "core.dictionary.updated", RoutingKeys: []string{"dictionary.updated"}},
		{Name: "core.template.proposed", RoutingKeys: []string{"template.proposed"}},
	}
}

// QueueDeclaration is everything needed to declare one queue.
type QueueDeclaration struct {
	Name      string
	Durable   bool
	Arguments map[string]any
	// BindingKeys are bound to Exchange. Retry and dead-letter queues have none:
	// messages reach them only by being republished by name.
	BindingKeys []string
}

// Topology is the full broker layout.
type Topology struct {
	Exchange string
	Queues   []QueueDeclaration
}

// DefaultTopology returns the exchange with every main queue, its retry queues
// and its dead-letter queue. A retry queue holds a message for its TTL and then
// dead-letters it through the default exchange back to the main queue.
func DefaultTopology() Topology {
	t := Topology{Exchange: Exchange}
	for _, q := range Queues() {
		t.Queues = append(t.Queues, QueueDeclaration{
			Name:        q.Name,
			Durable:     true,
			BindingKeys: q.RoutingKeys,
		})
		for _, d := range RetryDelays {
			t.Queues = append(t.Queues, QueueDeclaration{
				Name:    RetryQueueName(q.Name, d),
				Durable: true,
				Arguments: map[string]any{
					"x-message-ttl":             d.Milliseconds(),
					"x-dead-letter-exchange":    "",
					"x-dead-letter-routing-key": q.Name,
				},
			})
		}
		t.Queues = append(t.Queues, QueueDeclaration{Name: DLQName(q.Name), Durable: true})
	}
	return t
}

// RetryQueueName is the name of queue's retry queue for delay, such as
// "ai.feedback.retry.10s".
func RetryQueueName(queue string, delay time.Duration) string {
	return fmt.Sprintf("%s.retry.%s", queue, shortDuration(delay))
}

// DLQName is the name of queue's dead-letter queue.
func DLQName(queue string) string { return queue + ".dlq" }

// NextQueue says where a message that has just failed processing goes.
// attempt is the number of failed attempts so far, counting this one, so it
// starts at 1. The first failure goes to the shortest retry queue, later ones
// to longer queues (the last delay repeats), and attempt MaxAttempts goes to
// the dead-letter queue.
func NextQueue(queue string, attempt int) (name string, dead bool) {
	if attempt >= MaxAttempts {
		return DLQName(queue), true
	}
	i := max(attempt-1, 0)
	i = min(i, len(RetryDelays)-1)
	return RetryQueueName(queue, RetryDelays[i]), false
}

// shortDuration formats whole minutes, whole seconds and (for tests that
// shorten the delays) milliseconds as "1m", "10s" and "200ms".
func shortDuration(d time.Duration) string {
	if d%time.Second != 0 {
		return fmt.Sprintf("%dms", d.Milliseconds())
	}
	if d%time.Minute == 0 {
		return fmt.Sprintf("%dm", int(d/time.Minute))
	}
	return fmt.Sprintf("%ds", int(d/time.Second))
}
