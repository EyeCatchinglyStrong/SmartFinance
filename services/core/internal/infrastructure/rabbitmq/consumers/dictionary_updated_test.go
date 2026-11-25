package consumers_test

import (
	"context"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq/consumers"
)

type fakeInvalidator struct {
	calls int
	err   error
}

func (f *fakeInvalidator) Invalidate(context.Context) error {
	f.calls++
	return f.err
}

func TestDictionaryUpdatedInvalidatesTheCache(t *testing.T) {
	inv := &fakeInvalidator{}
	h := consumers.DictionaryUpdated(inv)
	// The body is a CloudEvent the consumer does not need to read: any
	// dictionary.updated message means "drop the cached delta".
	if err := h(context.Background(), rabbitmq.Delivery{RoutingKey: "dictionary.updated", Body: []byte(`{"specversion":"1.0"}`)}); err != nil {
		t.Fatalf("handler: %v", err)
	}
	if inv.calls != 1 {
		t.Errorf("Invalidate calls = %d, want 1", inv.calls)
	}
}

func TestDictionaryUpdatedReturnsInvalidationErrorsForRetry(t *testing.T) {
	inv := &fakeInvalidator{err: errors.New("redis down")}
	if err := consumers.DictionaryUpdated(inv)(context.Background(), rabbitmq.Delivery{}); err == nil {
		t.Fatal("want the error so the message goes to a retry queue, not lost")
	}
}
