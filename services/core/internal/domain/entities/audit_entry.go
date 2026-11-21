package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// AuditEntry represents an append-only audit record in core.audit_log.
// Invariant INV-9: must never contain raw financial content.
type AuditEntry struct {
	ID         int64
	OccurredAt time.Time
	ActorType  enums.ActorType
	ActorID    *uuidv7.UUID
	Action     string
	TargetType *string
	TargetID   *string
	RequestID  *string
	Meta       []byte
}
