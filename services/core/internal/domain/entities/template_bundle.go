package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// TemplateBundle represents an immutable signed template bundle.
type TemplateBundle struct {
	Version         int
	TaxonomyVersion int
	Bundle          []byte
	Signature       []byte
	KeyID           string
	PublishedAt     time.Time
	PublishedBy     *uuidv7.UUID
}
