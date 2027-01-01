package consumers_test

import (
	"context"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq/consumers"
)

type recordingApplier struct {
	eventID string
	data    string
	calls   int
}

func (r *recordingApplier) HandleCompleted(_ context.Context, eventID string, data []byte) error {
	r.calls++
	r.eventID, r.data = eventID, string(data)
	return nil
}

func TestClassifyResults_PassesEnvelopeIDAndData(t *testing.T) {
	applier := &recordingApplier{}
	handler := consumers.ClassifyResults(applier)

	body := `{"specversion":"1.0","id":"evt-1","type":"classify.job.completed","data":{"jobId":"j1"}}`
	if err := handler(context.Background(), rabbitmq.Delivery{Body: []byte(body)}); err != nil {
		t.Fatalf("handler: %v", err)
	}
	if applier.eventID != "evt-1" || applier.data != `{"jobId":"j1"}` {
		t.Errorf("got id %q data %q", applier.eventID, applier.data)
	}

	if err := handler(context.Background(), rabbitmq.Delivery{Body: []byte("not json")}); err == nil {
		t.Error("expected an error for an undecodable message")
	}
	if applier.calls != 1 {
		t.Errorf("applier calls = %d, want 1", applier.calls)
	}
}
