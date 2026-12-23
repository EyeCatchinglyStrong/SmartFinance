package consumers

import (
	"context"
	"encoding/json"
	"fmt"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
)

// ClassifyResultsQueue is the queue bound to the classify.job.completed routing
// key (topology.go).
const ClassifyResultsQueue = "core.classify.results"

// ClassifyResultApplier stores the AI worker's result on a job. It must be
// idempotent per event id.
type ClassifyResultApplier interface {
	HandleCompleted(ctx context.Context, eventID string, data []byte) error
}

// ClassifyResults returns the handler for classify.job.completed messages (007
// FR-022). The body is a CloudEvents envelope; its id drives idempotency. A
// message that cannot be decoded returns an error so it reaches the
// dead-letter queue instead of being lost.
func ClassifyResults(applier ClassifyResultApplier) rabbitmq.Handler {
	return func(ctx context.Context, d rabbitmq.Delivery) error {
		var env outbox.Envelope
		if err := json.Unmarshal(d.Body, &env); err != nil {
			return fmt.Errorf("decode envelope: %w", err)
		}
		return applier.HandleCompleted(ctx, env.ID, env.Data)
	}
}
