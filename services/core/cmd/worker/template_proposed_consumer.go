package main

import (
	"context"
	"fmt"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

// TemplateProposedConsumer processes incoming template.proposed RabbitMQ messages idempotently.
type TemplateProposedConsumer struct {
	svc *admin.ProposalService
}

func NewTemplateProposedConsumer(svc *admin.ProposalService) *TemplateProposedConsumer {
	return &TemplateProposedConsumer{svc: svc}
}

// HandleMessage decodes eventID and forwards the raw JSON payload to ProposalService.HandleTemplateProposed.
// Any malformed payload returns an error so the broker routes it to the DLQ.
func (c *TemplateProposedConsumer) HandleMessage(ctx context.Context, eventIDStr string, body []byte) error {
	eventID, err := uuidv7.Parse(eventIDStr)
	if err != nil {
		return fmt.Errorf("invalid event_id %q: %w", eventIDStr, err)
	}
	return c.svc.HandleTemplateProposed(ctx, eventID, body)
}
