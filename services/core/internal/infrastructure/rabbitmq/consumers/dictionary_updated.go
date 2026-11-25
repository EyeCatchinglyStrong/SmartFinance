// Package consumers holds the RabbitMQ message handlers of core-worker.
package consumers

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
)

// DictionaryUpdatedQueue is the queue bound to the dictionary.updated routing
// key (topology.go).
const DictionaryUpdatedQueue = "core.dictionary.updated"

// DictionaryInvalidator drops the cached merchant-dictionary deltas.
type DictionaryInvalidator interface {
	Invalidate(ctx context.Context) error
}

// DictionaryUpdated returns the handler for dictionary.updated messages (007
// FR-024). The AI service publishes one after it promotes or demotes a
// merchant. The message body is not needed: any message means the cached deltas
// are stale. Invalidating twice is harmless, so redelivery is safe. An error
// sends the message to a retry queue so the cache is not left stale.
func DictionaryUpdated(inv DictionaryInvalidator) rabbitmq.Handler {
	return func(ctx context.Context, _ rabbitmq.Delivery) error {
		return inv.Invalidate(ctx)
	}
}
