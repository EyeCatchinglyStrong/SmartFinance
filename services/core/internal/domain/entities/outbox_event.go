package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// OutboxEvent represents a transactional outbox message to be relayed to RabbitMQ.
type OutboxEvent struct {
	ID          uuidv7.UUID
	EventID     string
	Topic       string
	RoutingKey  string
	Payload     []byte
	Status      enums.OutboxStatus
	RetryCount  int
	LastError   *string
	CreatedAt   time.Time
	PublishedAt *time.Time
}

// ProcessedEvent represents a deduplication record for idempotent consumer execution.
type ProcessedEvent struct {
	EventID     string
	Consumer    string
	ProcessedAt time.Time
}
