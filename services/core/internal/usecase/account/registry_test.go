package account

import (
	"context"
	"errors"
	"fmt"
	"reflect"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type spyHandler struct {
	name string
	err  error
	log  *[]string
}

func (s *spyHandler) Name() string { return s.name }

func (s *spyHandler) DeleteUser(ctx context.Context, f ports.RepositoryFactory, userID uuidv7.UUID) error {
	*s.log = append(*s.log, s.name)
	return s.err
}

func TestDeletionRegistry_RunsInRegistrationOrder(t *testing.T) {
	var order []string
	reg := NewDeletionRegistry(
		&spyHandler{name: "devices", log: &order},
		&spyHandler{name: "refresh_tokens", log: &order},
	)
	reg.Register(&spyHandler{name: "sync_replica", log: &order})
	reg.Register(nil) // nil handlers are safely ignored

	if len(reg.Handlers()) != 3 {
		t.Fatalf("expected 3 handlers, got %d", len(reg.Handlers()))
	}

	err := reg.RunAll(context.Background(), nil, uuidv7.New())
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	want := []string{"devices", "refresh_tokens", "sync_replica"}
	if !reflect.DeepEqual(order, want) {
		t.Fatalf("order = %v, want %v", order, want)
	}
}

func TestDeletionRegistry_StopsOnErrorAndRollsBackDeleteUseCase(t *testing.T) {
	hmac := NewHMACHasher([]byte("pepper")).Sum("+989121112233")
	u := &entities.User{
		ID:        uuidv7.New(),
		PhoneHMAC: hmac,
	}
	s := &fakeStore{
		users: map[string]*entities.User{
			fmt.Sprintf("%x", hmac): u,
		},
	}

	var order []string
	boom := errors.New("redis unavailable")
	reg := NewDeletionRegistry(
		&spyHandler{name: "devices", log: &order},
		&spyHandler{name: "refresh_tokens", err: boom, log: &order},
		&spyHandler{name: "sync_replica", log: &order},
	)

	uc := NewDeleteUseCase(fakeUoW{s: s}, NewHMACHasher([]byte("pepper")), NewHMACHasher([]byte("contrib"))).
		WithRegistry(reg)

	_, err := uc.ByPhone(context.Background(), "+989121112233")
	if !errors.Is(err, boom) {
		t.Fatalf("expected boom error, got %v", err)
	}
	wantOrder := []string{"devices", "refresh_tokens"}
	if !reflect.DeepEqual(order, wantOrder) {
		t.Fatalf("order = %v, want %v (must stop on first failure)", order, wantOrder)
	}
	if s.committed {
		t.Fatal("transaction must not commit when a deletion handler fails")
	}
	if len(s.deleted) != 0 {
		t.Fatal("user soft-delete must roll back when a deletion handler fails")
	}
}
