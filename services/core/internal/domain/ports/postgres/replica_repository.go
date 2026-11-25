package postgres

import (
	"context"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// ReplicaRecord is a generic envelope for pushing a synced row into one of the 6 core.replica_* tables.
type ReplicaRecord struct {
	Table     string
	UserID    uuidv7.UUID
	ID        uuidv7.UUID
	Version   int
	UpdatedAt time.Time
	DeviceID  uuidv7.UUID
	DeletedAt *time.Time
	Plaintext map[string]any
	Encrypted map[string][]byte
}

// UpsertOutcome indicates whether a single-statement LWW upsert applied or was stale.
type UpsertOutcome string

const (
	UpsertApplied UpsertOutcome = "applied"
	UpsertStale   UpsertOutcome = "stale"
)

// ReplicaChange is a row returned by PullChanges from core.replica_changes.
type ReplicaChange struct {
	TableName string
	UserID    uuidv7.UUID
	ID        uuidv7.UUID
	Version   int
	UpdatedAt time.Time
	DeviceID  uuidv7.UUID
	DeletedAt *time.Time
	ServerSeq int64
}

// SyncStatus summarizes a user's cloud sync state.
type SyncStatus struct {
	RecordCount   int64
	LastPushAt    *time.Time
	ActiveDevices int
}

// MonthlyRollup is an aggregated monthly spending/income bucket in Jalali yyyymm.
type MonthlyRollup struct {
	UserID     uuidv7.UUID
	PeriodYM   int
	CategoryID string
	Direction  string
	SumMinor   int64
	Count      int
}

// ReplicaRepository persists encrypted cloud sync replica records and monthly rollups.
type ReplicaRepository interface {
	UpsertRecord(ctx context.Context, rec *ReplicaRecord) (UpsertOutcome, int64, error)
	PullChanges(ctx context.Context, userID uuidv7.UUID, afterSeq int64, limit int) ([]ReplicaChange, bool, error)
	TouchSyncDevice(ctx context.Context, userID, deviceID uuidv7.UUID, pushedAt, pulledAt *time.Time) error
	GetSyncStatus(ctx context.Context, userID uuidv7.UUID) (*SyncStatus, error)
	ApplyRollupDelta(ctx context.Context, userID uuidv7.UUID, periodYM int, categoryID, direction string, deltaMinor int64, deltaCount int) error
	RecomputeMonthlyRollups(ctx context.Context, userID uuidv7.UUID) ([]MonthlyRollup, error)
	DeleteAllForUser(ctx context.Context, userID uuidv7.UUID) error
}
