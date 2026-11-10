package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
)

// TaxonomyVersion represents a published global taxonomy version.
type TaxonomyVersion struct {
	Version     int
	PublishedAt time.Time
	IDMapping   []byte
}

// TaxonomyCategory represents an individual category in the global taxonomy hierarchy.
type TaxonomyCategory struct {
	ID              string
	ParentID        *string
	TaxonomyVersion int
	LabelFA         string
	LabelEN         string
	DescriptionFA   *string
	Icon            string
	ColorToken      string
	Kind            enums.CategoryKind
	SortOrder       int
	IsActive        int
}
