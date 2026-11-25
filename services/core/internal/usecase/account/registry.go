package account

import (
	"context"
	"fmt"
	"sync"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// UserDeletionHandler participates in atomic user deletion inside a UnitOfWork transaction.
// Any non-nil error aborts the deletion and rolls back the entire transaction.
type UserDeletionHandler interface {
	Name() string
	DeleteUser(ctx context.Context, f ports.RepositoryFactory, userID uuidv7.UUID) error
}

// DeletionRegistry maintains an ordered list of UserDeletionHandler instances
// executed during account deletion (017 FR-042, R1).
type DeletionRegistry struct {
	mu       sync.RWMutex
	handlers []UserDeletionHandler
}

// NewDeletionRegistry constructs a DeletionRegistry pre-populated with handlers.
func NewDeletionRegistry(handlers ...UserDeletionHandler) *DeletionRegistry {
	r := &DeletionRegistry{}
	for _, h := range handlers {
		r.Register(h)
	}
	return r
}

// Register appends a non-nil handler to the registry.
func (r *DeletionRegistry) Register(h UserDeletionHandler) {
	if h == nil {
		return
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	r.handlers = append(r.handlers, h)
}

// Handlers returns a snapshot of registered handlers in registration order.
func (r *DeletionRegistry) Handlers() []UserDeletionHandler {
	r.mu.RLock()
	defer r.mu.RUnlock()
	out := make([]UserDeletionHandler, len(r.handlers))
	copy(out, r.handlers)
	return out
}

// RunAll invokes every registered handler in order inside the caller's transaction.
func (r *DeletionRegistry) RunAll(ctx context.Context, f ports.RepositoryFactory, userID uuidv7.UUID) error {
	for _, h := range r.Handlers() {
		if err := h.DeleteUser(ctx, f, userID); err != nil {
			return fmt.Errorf("deletion handler %q: %w", h.Name(), err)
		}
	}
	return nil
}
