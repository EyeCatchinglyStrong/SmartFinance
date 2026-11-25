package postgres

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type replicaTableSpec struct {
	sqlTable  string
	plaintext []string
	encrypted []string
}

var replicaTableSpecs = map[string]replicaTableSpec{
	"accounts": {
		sqlTable:  "core.replica_accounts",
		plaintext: []string{"kind", "bank_id", "initial_balance_minor", "reported_balance_minor", "reported_at", "is_primary", "archived_at", "color_token"},
		encrypted: []string{"alias", "bin6", "last4"},
	},
	"transactions": {
		sqlTable:  "core.replica_transactions",
		plaintext: []string{"account_id", "occurred_at", "amount_minor", "currency", "direction", "type", "category_id", "user_category_id", "class_level", "status", "source", "transfer_group_id"},
		encrypted: []string{"merchant_name", "merchant_key", "note", "reference_code"},
	},
	"transaction_splits": {
		sqlTable:  "core.replica_transaction_splits",
		plaintext: []string{"transaction_id", "category_id", "user_category_id", "amount_minor", "is_business"},
		encrypted: []string{"note"},
	},
	"user_categories": {
		sqlTable:  "core.replica_user_categories",
		plaintext: []string{"parent_category_id", "icon", "color_token"},
		encrypted: []string{"name"},
	},
	"rules": {
		sqlTable:  "core.replica_rules",
		plaintext: []string{"category_id", "user_category_id", "match_kind", "priority"},
		encrypted: []string{"pattern"},
	},
	"budgets": {
		sqlTable:  "core.replica_budgets",
		plaintext: []string{"category_id", "user_category_id", "limit_amount_minor", "currency", "effective_from_ym", "removed_from_ym"},
		encrypted: nil,
	},
}

type replicaRepository struct {
	db *gorm.DB
}

func NewReplicaRepository(db *gorm.DB) postgres.ReplicaRepository {
	return &replicaRepository{db: db}
}

func (r *replicaRepository) UpsertRecord(ctx context.Context, rec *postgres.ReplicaRecord) (postgres.UpsertOutcome, int64, error) {
	spec, ok := replicaTableSpecs[rec.Table]
	if !ok {
		return "", 0, fmt.Errorf("unknown replica table %q", rec.Table)
	}

	cols := []string{"user_id", "id", "version", "updated_at", "device_id", "deleted_at"}
	args := []any{rec.UserID.ToGoogleUUID(), rec.ID.ToGoogleUUID(), rec.Version, rec.UpdatedAt.UTC(), rec.DeviceID.ToGoogleUUID(), rec.DeletedAt}
	updates := []string{
		"version = excluded.version",
		"updated_at = excluded.updated_at",
		"device_id = excluded.device_id",
		"deleted_at = excluded.deleted_at",
		"server_seq = nextval('core.replica_seq')",
		"received_at = now()",
	}

	for _, f := range spec.plaintext {
		if v, exists := rec.Plaintext[f]; exists {
			cols = append(cols, f)
			args = append(args, v)
			updates = append(updates, fmt.Sprintf("%s = excluded.%s", f, f))
		}
	}
	for _, f := range spec.encrypted {
		if v, exists := rec.Encrypted[f]; exists {
			col := f + "_enc"
			cols = append(cols, col)
			args = append(args, v)
			updates = append(updates, fmt.Sprintf("%s = excluded.%s", col, col))
		}
	}

	placeholders := make([]string, len(cols))
	for i := range cols {
		placeholders[i] = "?"
	}

	query := fmt.Sprintf(`
		INSERT INTO %s (%s)
		VALUES (%s)
		ON CONFLICT (user_id, id) DO UPDATE SET
			%s
		WHERE (excluded.updated_at, excluded.version, excluded.device_id) > (%s.updated_at, %s.version, %s.device_id)
		RETURNING server_seq
	`, spec.sqlTable, strings.Join(cols, ", "), strings.Join(placeholders, ", "), strings.Join(updates, ", "), spec.sqlTable, spec.sqlTable, spec.sqlTable)

	var serverSeq int64
	err := r.db.WithContext(ctx).Raw(query, args...).Row().Scan(&serverSeq)
	if err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return postgres.UpsertStale, 0, nil
		}
		return "", 0, err
	}
	return postgres.UpsertApplied, serverSeq, nil
}

type replicaChangeRow struct {
	TableName string     `gorm:"column:table_name"`
	UserID    uuid.UUID  `gorm:"column:user_id"`
	ID        uuid.UUID  `gorm:"column:id"`
	Version   int        `gorm:"column:version"`
	UpdatedAt time.Time  `gorm:"column:updated_at"`
	DeviceID  uuid.UUID  `gorm:"column:device_id"`
	DeletedAt *time.Time `gorm:"column:deleted_at"`
	ServerSeq int64      `gorm:"column:server_seq"`
}

func (r *replicaRepository) PullChanges(ctx context.Context, userID uuidv7.UUID, afterSeq int64, limit int) ([]postgres.ReplicaChange, bool, error) {
	if limit <= 0 || limit > 500 {
		limit = 500
	}
	var rows []replicaChangeRow
	err := r.db.WithContext(ctx).Raw(`
		SELECT table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq
		FROM core.replica_changes
		WHERE user_id = ? AND server_seq > ?
		ORDER BY server_seq ASC
		LIMIT ?
	`, userID.ToGoogleUUID(), afterSeq, limit+1).Scan(&rows).Error
	if err != nil {
		return nil, false, err
	}
	hasMore := len(rows) > limit
	if hasMore {
		rows = rows[:limit]
	}
	out := make([]postgres.ReplicaChange, len(rows))
	for i, row := range rows {
		out[i] = postgres.ReplicaChange{
			TableName: row.TableName,
			UserID:    uuidv7.FromGoogleUUID(row.UserID),
			ID:        uuidv7.FromGoogleUUID(row.ID),
			Version:   row.Version,
			UpdatedAt: row.UpdatedAt,
			DeviceID:  uuidv7.FromGoogleUUID(row.DeviceID),
			DeletedAt: row.DeletedAt,
			ServerSeq: row.ServerSeq,
		}
	}
	return out, hasMore, nil
}

func (r *replicaRepository) TouchSyncDevice(ctx context.Context, userID, deviceID uuidv7.UUID, pushedAt, pulledAt *time.Time) error {
	return r.db.WithContext(ctx).Exec(`
		INSERT INTO core.sync_devices (user_id, device_id, last_push_at, last_pull_at)
		VALUES (?, ?, ?, ?)
		ON CONFLICT (user_id, device_id) DO UPDATE SET
			last_push_at = COALESCE(excluded.last_push_at, core.sync_devices.last_push_at),
			last_pull_at = COALESCE(excluded.last_pull_at, core.sync_devices.last_pull_at)
	`, userID.ToGoogleUUID(), deviceID.ToGoogleUUID(), pushedAt, pulledAt).Error
}

func (r *replicaRepository) GetSyncStatus(ctx context.Context, userID uuidv7.UUID) (*postgres.SyncStatus, error) {
	uid := userID.ToGoogleUUID()
	var count int64
	if err := r.db.WithContext(ctx).Raw(`SELECT COUNT(*) FROM core.replica_changes WHERE user_id = ? AND deleted_at IS NULL`, uid).Scan(&count).Error; err != nil {
		return nil, err
	}
	var lastPush *time.Time
	var activeDevices int
	if err := r.db.WithContext(ctx).Raw(`
		SELECT MAX(last_push_at), COUNT(*) FILTER (WHERE COALESCE(last_push_at, last_pull_at) >= now() - interval '30 days')
		FROM core.sync_devices
		WHERE user_id = ?
	`, uid).Row().Scan(&lastPush, &activeDevices); err != nil {
		return nil, err
	}
	return &postgres.SyncStatus{
		RecordCount:   count,
		LastPushAt:    lastPush,
		ActiveDevices: activeDevices,
	}, nil
}

func (r *replicaRepository) ApplyRollupDelta(ctx context.Context, userID uuidv7.UUID, periodYM int, categoryID, direction string, deltaMinor int64, deltaCount int) error {
	return r.db.WithContext(ctx).Exec(`
		INSERT INTO core.monthly_rollups (user_id, period_ym, category_id, direction, sum_minor, count)
		VALUES (?, ?, ?, ?, ?, ?)
		ON CONFLICT (user_id, period_ym, category_id, direction) DO UPDATE SET
			sum_minor = core.monthly_rollups.sum_minor + excluded.sum_minor,
			count = core.monthly_rollups.count + excluded.count
	`, userID.ToGoogleUUID(), periodYM, categoryID, direction, deltaMinor, deltaCount).Error
}

type rollupRow struct {
	UserID     uuid.UUID `gorm:"column:user_id"`
	PeriodYM   int       `gorm:"column:period_ym"`
	CategoryID string    `gorm:"column:category_id"`
	Direction  string    `gorm:"column:direction"`
	SumMinor   int64     `gorm:"column:sum_minor"`
	Count      int       `gorm:"column:count"`
}

func (r *replicaRepository) RecomputeMonthlyRollups(ctx context.Context, userID uuidv7.UUID) ([]postgres.MonthlyRollup, error) {
	var rows []rollupRow
	err := r.db.WithContext(ctx).Raw(`
		SELECT user_id, period_ym, category_id, direction, sum_minor, count
		FROM core.monthly_rollups
		WHERE user_id = ? AND count > 0
		ORDER BY period_ym ASC, category_id ASC, direction ASC
	`, userID.ToGoogleUUID()).Scan(&rows).Error
	if err != nil {
		return nil, err
	}
	out := make([]postgres.MonthlyRollup, len(rows))
	for i, row := range rows {
		out[i] = postgres.MonthlyRollup{
			UserID:     uuidv7.FromGoogleUUID(row.UserID),
			PeriodYM:   row.PeriodYM,
			CategoryID: row.CategoryID,
			Direction:  row.Direction,
			SumMinor:   row.SumMinor,
			Count:      row.Count,
		}
	}
	return out, nil
}

func (r *replicaRepository) DeleteAllForUser(ctx context.Context, userID uuidv7.UUID) error {
	uid := userID.ToGoogleUUID()
	return r.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		for _, tbl := range []string{
			"core.replica_accounts",
			"core.replica_transactions",
			"core.replica_transaction_splits",
			"core.replica_user_categories",
			"core.replica_rules",
			"core.replica_budgets",
			"core.sync_devices",
			"core.monthly_rollups",
		} {
			if err := tx.Exec(fmt.Sprintf("DELETE FROM %s WHERE user_id = ?", tbl), uid).Error; err != nil {
				return err
			}
		}
		return nil
	})
}
