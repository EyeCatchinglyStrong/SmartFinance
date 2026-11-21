package account

import (
	"context"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// Synthetic number: not a real subscriber.
const testPhone = "+989000000001"

// fakeStore records what the use case wrote. Interfaces are embedded so only
// the methods the use case calls need implementing.
type fakeStore struct {
	users      map[string]*entities.User // by hex(phone hmac)
	deleted    []uuidv7.UUID
	outbox     []*entities.OutboxEvent
	audit      []*entities.AuditEntry
	failOutbox error
	failAudit  error
	txRuns     int
	committed  bool
}

type fakeUsers struct {
	postgres.UserRepository
	s *fakeStore
}

func (f fakeUsers) GetByPhoneHMAC(_ context.Context, h []byte) (*entities.User, error) {
	if u, ok := f.s.users[fmt.Sprintf("%x", h)]; ok {
		return u, nil
	}
	return nil, fmt.Errorf("%w: record not found", postgres.ErrNotFound)
}

func (f fakeUsers) SoftDelete(_ context.Context, id uuidv7.UUID) error {
	f.s.deleted = append(f.s.deleted, id)
	return nil
}

type fakeOutbox struct {
	postgres.OutboxRepository
	s *fakeStore
}

func (f fakeOutbox) Create(_ context.Context, e *entities.OutboxEvent) error {
	if f.s.failOutbox != nil {
		return f.s.failOutbox
	}
	f.s.outbox = append(f.s.outbox, e)
	return nil
}

type fakeAudit struct {
	postgres.AuditLogRepository
	s *fakeStore
}

func (f fakeAudit) Append(_ context.Context, e *entities.AuditEntry) error {
	if f.s.failAudit != nil {
		return f.s.failAudit
	}
	f.s.audit = append(f.s.audit, e)
	return nil
}

type fakeFactory struct {
	ports.RepositoryFactory
	s *fakeStore
}

func (f fakeFactory) Users() postgres.UserRepository        { return fakeUsers{s: f.s} }
func (f fakeFactory) Outbox() postgres.OutboxRepository     { return fakeOutbox{s: f.s} }
func (f fakeFactory) AuditLog() postgres.AuditLogRepository { return fakeAudit{s: f.s} }

// fakeUoW mimics a transaction: writes made before an error are discarded.
type fakeUoW struct{ s *fakeStore }

func (u fakeUoW) Factory() ports.RepositoryFactory { return fakeFactory{s: u.s} }

func (u fakeUoW) WithIsolation(sql.IsolationLevel) ports.UnitOfWork { return u }

func (u fakeUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	u.s.txRuns++
	before := *u.s
	if err := fn(fakeFactory{s: u.s}); err != nil {
		*u.s = before
		return err
	}
	u.s.committed = true
	return nil
}

var (
	phoneKey = []byte("test-phone-pepper")
	feedKey  = []byte("test-feedback-key")
)

func newStore(t *testing.T) (*fakeStore, *entities.User) {
	t.Helper()
	u := &entities.User{ID: uuidv7.New(), Role: enums.UserRoleUser}
	s := &fakeStore{users: map[string]*entities.User{
		fmt.Sprintf("%x", NewHMACHasher(phoneKey).Sum(testPhone)): u,
	}}
	return s, u
}

func newUseCase(s *fakeStore) *DeleteUseCase {
	uc := NewDeleteUseCase(fakeUoW{s: s}, NewHMACHasher(phoneKey), NewHMACHasher(feedKey))
	uc.now = func() time.Time { return time.Date(2026, 11, 13, 12, 0, 0, 0, time.UTC) }
	uc.newEventID = func() string { return "evt-1" }
	return uc
}

func TestByPhone_DeletesAndEmitsEventAndAudit(t *testing.T) {
	s, user := newStore(t)

	res, err := newUseCase(s).ByPhone(context.Background(), testPhone)
	if err != nil {
		t.Fatalf("ByPhone: %v", err)
	}
	if res.UserID != user.ID.String() || res.EventID != "evt-1" {
		t.Errorf("result = %+v", res)
	}
	if len(s.deleted) != 1 || s.deleted[0] != user.ID {
		t.Errorf("soft-deleted = %v, want [%s]", s.deleted, user.ID)
	}

	if len(s.outbox) != 1 {
		t.Fatalf("outbox events = %d, want 1", len(s.outbox))
	}
	ev := s.outbox[0]
	if ev.RoutingKey != "user.deleted" || ev.Topic != "sf.events" || ev.EventID != "evt-1" || ev.Status != enums.OutboxStatusPending {
		t.Errorf("event = %+v", ev)
	}
	var data struct {
		ContributorHMAC string `json:"contributorHmac"`
	}
	if err := json.Unmarshal(ev.Payload, &data); err != nil {
		t.Fatalf("payload is not the expected JSON: %v (%s)", err, ev.Payload)
	}
	got, err := base64.StdEncoding.DecodeString(data.ContributorHMAC)
	if err != nil {
		t.Fatalf("contributorHmac is not base64: %v", err)
	}
	want := NewHMACHasher(feedKey).Sum(user.ID.String())
	if string(got) != string(want) {
		t.Error("contributorHmac must be HMAC(feedback key, user id)")
	}

	if len(s.audit) != 1 {
		t.Fatalf("audit entries = %d, want 1", len(s.audit))
	}
	a := s.audit[0]
	if a.Action != "account.delete" || a.ActorType != enums.ActorTypeAdmin || a.TargetType == nil || *a.TargetType != "user" || a.TargetID == nil || *a.TargetID != user.ID.String() {
		t.Errorf("audit entry = %+v", a)
	}
}

func TestByPhone_NothingStoredContainsThePhoneNumber(t *testing.T) {
	s, _ := newStore(t)
	if _, err := newUseCase(s).ByPhone(context.Background(), testPhone); err != nil {
		t.Fatal(err)
	}
	digits := strings.TrimPrefix(testPhone, "+")
	for _, text := range []string{string(s.outbox[0].Payload), string(s.audit[0].Meta), *s.audit[0].TargetID} {
		if strings.Contains(text, digits) {
			t.Errorf("phone number leaked into %q", text)
		}
	}
}

func TestByPhone_UnknownPhoneIsNotFound(t *testing.T) {
	s, _ := newStore(t)

	_, err := newUseCase(s).ByPhone(context.Background(), "+989000000002")
	var nf *exceptions.NotFoundError
	if !errors.As(err, &nf) {
		t.Fatalf("err = %v, want NotFoundError", err)
	}
	if len(s.deleted)+len(s.outbox)+len(s.audit) != 0 {
		t.Error("nothing may be written for an unknown user")
	}
}

func TestByPhone_AlreadyDeletedIsNotFound(t *testing.T) {
	s, _ := newStore(t)
	uc := newUseCase(s)
	if _, err := uc.ByPhone(context.Background(), testPhone); err != nil {
		t.Fatal(err)
	}
	// The repository hides soft-deleted users; model that.
	s.users = map[string]*entities.User{}

	_, err := uc.ByPhone(context.Background(), testPhone)
	var nf *exceptions.NotFoundError
	if !errors.As(err, &nf) {
		t.Fatalf("second delete: err = %v, want NotFoundError", err)
	}
	if len(s.outbox) != 1 {
		t.Errorf("a second run must not emit another event, got %d", len(s.outbox))
	}
}

func TestByPhone_FailureRollsEverythingBack(t *testing.T) {
	for name, set := range map[string]func(*fakeStore){
		"outbox fails": func(s *fakeStore) { s.failOutbox = errors.New("outbox down") },
		"audit fails":  func(s *fakeStore) { s.failAudit = errors.New("audit down") },
	} {
		t.Run(name, func(t *testing.T) {
			s, _ := newStore(t)
			set(s)

			if _, err := newUseCase(s).ByPhone(context.Background(), testPhone); err == nil {
				t.Fatal("want an error")
			}
			if len(s.deleted) != 0 || len(s.outbox) != 0 || len(s.audit) != 0 || s.committed {
				t.Errorf("a failed deletion must leave nothing behind: %+v", s)
			}
		})
	}
}

func TestHMACHasher(t *testing.T) {
	h := NewHMACHasher([]byte("k"))
	a, b := h.Sum("x"), h.Sum("x")
	if string(a) != string(b) || len(a) != 32 {
		t.Error("HMAC-SHA256 must be deterministic and 32 bytes")
	}
	if string(NewHMACHasher([]byte("other")).Sum("x")) == string(a) {
		t.Error("a different key must give a different hash")
	}
	if string(h.Sum("y")) == string(a) {
		t.Error("different data must give a different hash")
	}
}
