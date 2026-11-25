package outbox

import (
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

// ContentType is the AMQP content type of a structured-mode CloudEvents message.
const ContentType = "application/cloudevents+json"

// Envelope is a CloudEvents 1.0 event in structured JSON form. Type carries the
// routing key. Traceparent is the W3C trace context extension attribute.
type Envelope struct {
	SpecVersion     string          `json:"specversion"`
	ID              string          `json:"id"`
	Source          string          `json:"source"`
	Type            string          `json:"type"`
	Time            string          `json:"time"`
	DataContentType string          `json:"datacontenttype"`
	Traceparent     string          `json:"traceparent,omitempty"`
	Data            json.RawMessage `json:"data"`
}

// BuildEnvelope wraps an outbox event's payload in a CloudEvents envelope and
// returns its JSON. The payload must already be valid JSON.
func BuildEnvelope(ev *entities.OutboxEvent, source, traceparent string) ([]byte, error) {
	if len(ev.Payload) == 0 || !json.Valid(ev.Payload) {
		return nil, errors.New("outbox payload is not valid JSON")
	}
	env := Envelope{
		SpecVersion:     "1.0",
		ID:              ev.EventID,
		Source:          source,
		Type:            ev.RoutingKey,
		Time:            ev.CreatedAt.UTC().Format(time.RFC3339Nano),
		DataContentType: "application/json",
		Traceparent:     traceparent,
		Data:            json.RawMessage(ev.Payload),
	}
	body, err := json.Marshal(env)
	if err != nil {
		return nil, fmt.Errorf("encode CloudEvents envelope: %w", err)
	}
	return body, nil
}
