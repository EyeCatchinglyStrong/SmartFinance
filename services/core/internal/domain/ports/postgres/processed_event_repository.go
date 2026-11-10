package postgres

import (
	"context"
)

type ProcessedEventRepository interface {
	Record(ctx context.Context, eventID, consumer string) error
	Exists(ctx context.Context, eventID, consumer string) (bool, error)
}
