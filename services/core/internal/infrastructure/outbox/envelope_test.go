package outbox

import (
	"encoding/json"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

func sampleEvent() *entities.OutboxEvent {
	return &entities.OutboxEvent{
		EventID:    "evt-1",
		Topic:      "sf.events",
		RoutingKey: "classify.job.requested",
		Payload:    []byte(`{"job_id":"j1","items":[1,2]}`),
		CreatedAt:  time.Date(2026, 11, 13, 12, 0, 0, 5, time.FixedZone("x", 3*3600+1800)),
	}
}

func TestBuildEnvelopeFields(t *testing.T) {
	t.Parallel()

	body, err := BuildEnvelope(sampleEvent(), "smartfinance/core", "00-abc-def-01")
	if err != nil {
		t.Fatal(err)
	}
	var got map[string]any
	if err := json.Unmarshal(body, &got); err != nil {
		t.Fatalf("envelope is not JSON: %v", err)
	}

	want := map[string]any{
		"specversion":     "1.0",
		"id":              "evt-1",
		"source":          "smartfinance/core",
		"type":            "classify.job.requested",
		"datacontenttype": "application/json",
		"traceparent":     "00-abc-def-01",
		// 12:00:00 at UTC+03:30 is 08:30:00 UTC.
		"time": "2026-11-13T08:30:00.000000005Z",
	}
	for k, v := range want {
		if got[k] != v {
			t.Errorf("%s = %v, want %v", k, got[k], v)
		}
	}
	data, ok := got["data"].(map[string]any)
	if !ok || data["job_id"] != "j1" {
		t.Errorf("data should carry the payload as JSON, got %v", got["data"])
	}
}

func TestBuildEnvelopeOmitsEmptyTraceparent(t *testing.T) {
	t.Parallel()

	body, err := BuildEnvelope(sampleEvent(), "src", "")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(body), "traceparent") {
		t.Errorf("empty traceparent should be left out: %s", body)
	}
}

func TestBuildEnvelopeRejectsBadPayload(t *testing.T) {
	t.Parallel()

	for _, payload := range [][]byte{nil, {}, []byte("not json"), []byte(`{"a":`)} {
		ev := sampleEvent()
		ev.Payload = payload
		if _, err := BuildEnvelope(ev, "src", ""); err == nil {
			t.Errorf("payload %q should be rejected", payload)
		}
	}
}
