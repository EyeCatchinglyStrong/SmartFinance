package consumers

import (
	"context"
	"encoding/json"
	"fmt"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
)

// TemplateProposedQueue is the queue bound to the template.proposed routing key
// (topology.go).
const TemplateProposedQueue = "core.template.proposed"

// TemplateProposedApplier stores a proposed SMS template. It must be idempotent
// per event id.
type TemplateProposedApplier interface {
	HandleMessage(ctx context.Context, eventID string, body []byte) error
}

// TemplateProposed returns the handler for template.proposed messages (018
// FR-022). It passes the CloudEvents id and data on. A message that cannot be
// decoded returns an error so it reaches the dead-letter queue.
func TemplateProposed(applier TemplateProposedApplier) rabbitmq.Handler {
	return func(ctx context.Context, d rabbitmq.Delivery) error {
		var env outbox.Envelope
		if err := json.Unmarshal(d.Body, &env); err != nil {
			return fmt.Errorf("decode envelope: %w", err)
		}
		return applier.HandleMessage(ctx, env.ID, env.Data)
	}
}
