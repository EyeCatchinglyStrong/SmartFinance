// Package account holds account-level use cases.
package account

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	// UserDeletedRoutingKey is the routing key of the event the AI service
	// consumes to remove a contributor's feedback votes (007 US4 AS5).
	UserDeletedRoutingKey = "user.deleted"
	// EventsExchange is the topic exchange all events are published to.
	EventsExchange = "sf.events"
	// AuditActionDelete is the audit_log action written for a deletion.
	AuditActionDelete = "account.delete"
)

// Hasher turns an identifier into a keyed hash. Implementations use HMAC with
// a secret key, so the raw identifier never leaves the service.
type Hasher interface {
	Sum(data string) []byte
}

// HMACHasher is a Hasher using HMAC-SHA256 with a fixed key.
type HMACHasher struct{ key []byte }

// NewHMACHasher returns a Hasher keyed with key.
func NewHMACHasher(key []byte) HMACHasher {
	return HMACHasher{key: append([]byte(nil), key...)}
}

// Sum returns HMAC-SHA256(key, data).
func (h HMACHasher) Sum(data string) []byte {
	m := hmac.New(sha256.New, h.key)
	m.Write([]byte(data))
	return m.Sum(nil)
}

// DeleteResult says what a deletion did. It holds no personal data.
type DeleteResult struct {
	UserID  string
	EventID string
}

// DeleteUseCase soft-deletes an account and announces it to the AI service.
type DeleteUseCase struct {
	uow         ports.UnitOfWork
	phoneHasher Hasher
	contributor Hasher
	registry    *DeletionRegistry
	now         func() time.Time
	newEventID  func() string
}

// NewDeleteUseCase builds the use case. phoneHasher must be the same
// HMAC-SHA256(PHONE_PEPPER, E.164) that produces users.phone_hmac;
// contributorHasher is HMAC(FEEDBACK_HMAC_KEY, user_id) as used for
// feedback.submitted (FR-023).
func NewDeleteUseCase(uow ports.UnitOfWork, phoneHasher, contributorHasher Hasher) *DeleteUseCase {
	return &DeleteUseCase{
		uow:         uow,
		phoneHasher: phoneHasher,
		contributor: contributorHasher,
		now:         time.Now,
		newEventID:  func() string { return uuidv7.New().String() },
	}
}

// WithRegistry attaches a DeletionRegistry whose handlers execute inside the deletion transaction.
func (u *DeleteUseCase) WithRegistry(reg *DeletionRegistry) *DeleteUseCase {
	u.registry = reg
	return u
}

// userDeletedData is the protojson form of smartfinance.events.v1.UserDeleted
// (bytes are base64, field names are lowerCamelCase).
type userDeletedData struct {
	ContributorHMAC string `json:"contributorHmac"`
}

// ByPhone soft-deletes the active user with this E.164 phone number and, in
// the same transaction, writes the user.deleted outbox event and one audit
// entry. Neither the phone number nor any financial content is stored in the
// event or the audit entry (INV-9). It returns a NotFoundError when no active
// user has that number.
func (u *DeleteUseCase) ByPhone(ctx context.Context, phoneE164 string) (*DeleteResult, error) {
	var res *DeleteResult
	err := u.uow.WithTransaction(func(f ports.RepositoryFactory) error {
		user, err := f.Users().GetByPhoneHMAC(ctx, u.phoneHasher.Sum(phoneE164))
		if err != nil {
			if errors.Is(err, postgres.ErrNotFound) {
				return exceptions.NewNotFoundError("user", "no active user with that phone number")
			}
			return fmt.Errorf("find user: %w", err)
		}
		userID := user.ID.String()

		if u.registry != nil {
			if err := u.registry.RunAll(ctx, f, user.ID); err != nil {
				return err
			}
		}

		if err := f.Users().SoftDelete(ctx, user.ID); err != nil {
			return fmt.Errorf("soft delete user: %w", err)
		}

		payload, err := json.Marshal(userDeletedData{
			ContributorHMAC: base64.StdEncoding.EncodeToString(u.contributor.Sum(userID)),
		})
		if err != nil {
			return fmt.Errorf("encode event: %w", err)
		}
		now := u.now()
		eventID := u.newEventID()
		if err := f.Outbox().Create(ctx, &entities.OutboxEvent{
			ID:         uuidv7.New(),
			EventID:    eventID,
			Topic:      EventsExchange,
			RoutingKey: UserDeletedRoutingKey,
			Payload:    payload,
			Status:     enums.OutboxStatusPending,
			CreatedAt:  now,
		}); err != nil {
			return fmt.Errorf("write outbox event: %w", err)
		}

		target := "user"
		meta, _ := json.Marshal(map[string]string{"via": "admin_cli", "event_id": eventID})
		if err := f.AuditLog().Append(ctx, &entities.AuditEntry{
			OccurredAt: now,
			ActorType:  enums.ActorTypeAdmin,
			Action:     AuditActionDelete,
			TargetType: &target,
			TargetID:   &userID,
			Meta:       meta,
		}); err != nil {
			return fmt.Errorf("write audit entry: %w", err)
		}

		res = &DeleteResult{UserID: userID, EventID: eventID}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return res, nil
}
