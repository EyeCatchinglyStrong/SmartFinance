package sync

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const MaxPushBatch = 500

var (
	ErrBatchTooLarge  = errors.New("sync push batch exceeds 500 records")
	ErrGuestForbidden = errors.New("guest tokens cannot use cloud sync")
)

// UserFieldCipher abstracts AES-GCM field encryption bound to user_id|table|id|field.
type UserFieldCipher interface {
	Encrypt(dek []byte, userID, table, id, field string, plaintext []byte) ([]byte, error)
	Decrypt(dek []byte, userID, table, id, field string, ciphertext []byte) ([]byte, error)
}

// UserDEKProvider unwraps the authenticated user's 32-byte DEK.
type UserDEKProvider interface {
	UnwrapUserDEK(ctx context.Context, userID uuidv7.UUID) ([]byte, error)
}

// PushItem represents a single incoming change in POST /v1/sync/push.
type PushItem struct {
	Table     string         `json:"table"`
	ID        uuidv7.UUID    `json:"id"`
	Version   int            `json:"version"`
	UpdatedAt time.Time      `json:"updated_at"`
	DeviceID  uuidv7.UUID    `json:"device_id"`
	DeletedAt *time.Time     `json:"deleted_at,omitempty"`
	Payload   map[string]any `json:"payload"`
}

// PushResult reports the per-item outcome of POST /v1/sync/push.
type PushResult struct {
	Applied   int   `json:"applied"`
	Stale     int   `json:"stale"`
	ServerSeq int64 `json:"server_seq"`
}

// PullResult returns cursor-paged changes for GET /v1/sync/pull.
type PullResult struct {
	Changes []postgres.ReplicaChange `json:"changes"`
	NextSeq int64                    `json:"next_seq"`
	HasMore bool                     `json:"has_more"`
}

var encryptedFieldsByTable = map[string]map[string]struct{}{
	"accounts":           setOf("alias", "bin6", "last4"),
	"transactions":       setOf("merchant_name", "merchant_key", "note", "reference_code"),
	"transaction_splits": setOf("note"),
	"user_categories":    setOf("name"),
	"rules":              setOf("pattern"),
	"budgets":            setOf(),
}

// Service implements Cloud Sync push, pull, status, and user deletion (016).
type Service struct {
	repo   postgres.ReplicaRepository
	uow    ports.UnitOfWork
	cipher UserFieldCipher
	deks   UserDEKProvider
	nowFn  func() time.Time
}

// NewService constructs a Cloud Sync Service.
func NewService(repo postgres.ReplicaRepository, uow ports.UnitOfWork, cipher UserFieldCipher, deks UserDEKProvider) *Service {
	return &Service{
		repo:   repo,
		uow:    uow,
		cipher: cipher,
		deks:   deks,
		nowFn:  func() time.Time { return time.Now().UTC() },
	}
}

// Push validates and applies a batch of up to 500 records atomically in one transaction.
func (s *Service) Push(ctx context.Context, userID, deviceID uuidv7.UUID, isGuest bool, items []PushItem) (*PushResult, error) {
	if isGuest {
		return nil, ErrGuestForbidden
	}
	if len(items) > MaxPushBatch {
		return nil, ErrBatchTooLarge
	}

	now := s.nowFn()
	dek, err := s.deks.UnwrapUserDEK(ctx, userID)
	if err != nil {
		return nil, err
	}

	records := make([]*postgres.ReplicaRecord, len(items))
	for i, item := range items {
		if err := ValidateClockSkew(now, item.UpdatedAt); err != nil {
			return nil, fmt.Errorf("item %d: %w", i, err)
		}
		if err := ValidatePayloadFields(item.Table, item.Payload); err != nil {
			return nil, fmt.Errorf("item %d: %w", i, err)
		}
		encSet := encryptedFieldsByTable[item.Table]
		plain := make(map[string]any)
		enc := make(map[string][]byte)
		for k, v := range item.Payload {
			if _, isEnc := encSet[k]; isEnc {
				if v == nil {
					continue
				}
				str, ok := v.(string)
				if !ok {
					b, _ := json.Marshal(v)
					str = string(b)
				}
				ct, err := s.cipher.Encrypt(dek, userID.String(), item.Table, item.ID.String(), k, []byte(str))
				if err != nil {
					return nil, err
				}
				enc[k] = ct
			} else {
				if k == "initial_balance_minor" || k == "reported_balance_minor" || k == "amount_minor" || k == "limit_amount_minor" {
					if v != nil {
						parsed, err := ParseMinorUnits(v)
						if err != nil {
							return nil, fmt.Errorf("item %d field %s: %w", i, k, err)
						}
						plain[k] = parsed
						continue
					}
				}
				plain[k] = v
			}
		}
		records[i] = &postgres.ReplicaRecord{
			Table:     item.Table,
			UserID:    userID,
			ID:        item.ID,
			Version:   item.Version,
			UpdatedAt: item.UpdatedAt.UTC(),
			DeviceID:  item.DeviceID,
			DeletedAt: item.DeletedAt,
			Plaintext: plain,
			Encrypted: enc,
		}
	}

	res := &PushResult{}
	execFn := func() error {
		for _, rec := range records {
			outcome, seq, err := s.repo.UpsertRecord(ctx, rec)
			if err != nil {
				return err
			}
			if outcome == postgres.UpsertApplied {
				res.Applied++
				if seq > res.ServerSeq {
					res.ServerSeq = seq
				}
				if rec.Table == "transactions" && rec.DeletedAt == nil {
					if amt, ok := rec.Plaintext["amount_minor"].(int64); ok {
						cat, _ := rec.Plaintext["category_id"].(string)
						dir, _ := rec.Plaintext["direction"].(string)
						occ, _ := rec.Plaintext["occurred_at"].(time.Time)
						if occ.IsZero() {
							occ = rec.UpdatedAt
						}
						if err := s.repo.ApplyRollupDelta(ctx, userID, ToJalaliYM(occ), cat, dir, amt, 1); err != nil {
							return err
						}
					}
				}
			} else {
				res.Stale++
			}
		}
		ts := now
		return s.repo.TouchSyncDevice(ctx, userID, deviceID, &ts, nil)
	}

	if s.uow != nil {
		if err := s.uow.WithTransaction(func(_ ports.RepositoryFactory) error {
			return execFn()
		}); err != nil {
			return nil, err
		}
	} else {
		if err := execFn(); err != nil {
			return nil, err
		}
	}
	return res, nil
}

// Pull returns cursor-paged changes for userID after afterSeq.
func (s *Service) Pull(ctx context.Context, userID, deviceID uuidv7.UUID, isGuest bool, afterSeq int64, limit int) (*PullResult, error) {
	if isGuest {
		return nil, ErrGuestForbidden
	}
	changes, hasMore, err := s.repo.PullChanges(ctx, userID, afterSeq, limit)
	if err != nil {
		return nil, err
	}
	nextSeq := afterSeq
	for _, ch := range changes {
		if ch.ServerSeq > nextSeq {
			nextSeq = ch.ServerSeq
		}
	}
	ts := s.nowFn()
	_ = s.repo.TouchSyncDevice(ctx, userID, deviceID, nil, &ts)
	return &PullResult{Changes: changes, NextSeq: nextSeq, HasMore: hasMore}, nil
}

// Status returns record count, last push timestamp, and active device count for userID.
func (s *Service) Status(ctx context.Context, userID uuidv7.UUID, isGuest bool) (*postgres.SyncStatus, error) {
	if isGuest {
		return nil, ErrGuestForbidden
	}
	return s.repo.GetSyncStatus(ctx, userID)
}

// OnUserDeleted implements account.UserDeletionHandler (017 FR-032) by deleting all cloud replica rows for userID.
func (s *Service) OnUserDeleted(ctx context.Context, userID uuidv7.UUID) error {
	return s.repo.DeleteAllForUser(ctx, userID)
}
