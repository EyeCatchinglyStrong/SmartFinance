package admin

import (
	"context"

	"gorm.io/gorm"
)

// StatsRepository implements admin.StatsRepository using aggregate SQL queries (INV-9).
type StatsRepository struct {
	db *gorm.DB
}

// NewStatsRepository constructs a StatsRepository. db may be nil in DB-less runs.
func NewStatsRepository(db *gorm.DB) *StatsRepository {
	return &StatsRepository{db: db}
}

// AggregateCounts returns total users, guest devices, and linked devices without per-user rows.
func (r *StatsRepository) AggregateCounts(ctx context.Context) (usersTotal, devicesGuest, devicesLinked int64, err error) {
	if r.db == nil {
		return 0, 0, 0, nil
	}
	if err := r.db.WithContext(ctx).
		Raw(`SELECT COUNT(*) FROM core.users`).
		Scan(&usersTotal).Error; err != nil {
		return 0, 0, 0, err
	}
	var devCounts struct {
		Guest  int64 `gorm:"column:guest"`
		Linked int64 `gorm:"column:linked"`
	}
	if err := r.db.WithContext(ctx).
		Raw(`SELECT
			COALESCE(COUNT(*) FILTER (WHERE user_id IS NULL), 0) AS guest,
			COALESCE(COUNT(*) FILTER (WHERE user_id IS NOT NULL), 0) AS linked
		FROM core.devices`).
		Scan(&devCounts).Error; err != nil {
		return 0, 0, 0, err
	}
	return usersTotal, devCounts.Guest, devCounts.Linked, nil
}
