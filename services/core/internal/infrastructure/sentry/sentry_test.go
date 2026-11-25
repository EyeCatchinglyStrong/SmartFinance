package sentry

import (
	"strings"
	"testing"

	sentrygo "github.com/getsentry/sentry-go"
)

const evmAddr = "0x52908400098527886E0F7030069857D2E4169EE7"

func TestInit_DisabledWithoutDSN(t *testing.T) {
	flush, err := Init(Options{Service: "core-api"})
	if err != nil {
		t.Fatalf("Init without DSN returned error: %v", err)
	}
	if flush == nil {
		t.Fatal("flush must never be nil")
	}
	flush()
}

func TestInit_RejectsMalformedDSN(t *testing.T) {
	flush, err := Init(Options{DSN: "not a dsn", Service: "core-api"})
	if err == nil {
		t.Fatal("expected an error for a malformed DSN")
	}
	if flush == nil {
		t.Fatal("flush must never be nil, even on error")
	}
	flush()
}

func TestScrubEvent_StripsRequestAndPII(t *testing.T) {
	ev := &sentrygo.Event{
		Request: &sentrygo.Request{
			URL:         "https://api.example.test/v1/crypto/balances?a=1",
			Data:        `{"address":"` + evmAddr + `"}`,
			Headers:     map[string]string{"Authorization": "Bearer secret"},
			Cookies:     "session=abc",
			QueryString: "a=1",
		},
		ServerName: "host-1",
		User:       sentrygo.User{ID: "u-1", Email: "a@example.test", IPAddress: "10.0.0.1", Username: "name"},
	}

	got := ScrubEvent(ev, nil)
	if got == nil {
		t.Fatal("ScrubEvent must not drop the event")
	}
	if got.Request != nil {
		t.Errorf("Request must be removed, got %+v", got.Request)
	}
	if got.ServerName != "" {
		t.Errorf("ServerName must be cleared, got %q", got.ServerName)
	}
	if got.User.ID != "u-1" {
		t.Errorf("User.ID must be kept, got %q", got.User.ID)
	}
	if got.User.Email != "" || got.User.IPAddress != "" || got.User.Username != "" {
		t.Errorf("User must keep only the ID, got %+v", got.User)
	}
}

func TestScrubEvent_RedactsFreeText(t *testing.T) {
	ev := &sentrygo.Event{
		Message:   "failed for " + evmAddr,
		Exception: []sentrygo.Exception{{Type: "error", Value: "bad wallet " + evmAddr}},
		Contexts:  map[string]sentrygo.Context{"wallet": {"addr": evmAddr, "count": 3}},
		Tags:      map[string]string{"note": evmAddr},
		Breadcrumbs: []*sentrygo.Breadcrumb{
			{Message: "lookup " + evmAddr, Data: map[string]any{"a": evmAddr}},
			nil,
		},
	}

	got := ScrubEvent(ev, nil)

	check := func(name, s string) {
		t.Helper()
		if strings.Contains(s, evmAddr) {
			t.Errorf("%s still contains the address: %q", name, s)
		}
		if !strings.Contains(s, "[REDACTED_CRYPTO_ADDRESS]") {
			t.Errorf("%s was not redacted: %q", name, s)
		}
	}
	check("Message", got.Message)
	check("Exception", got.Exception[0].Value)
	check("Contexts", got.Contexts["wallet"]["addr"].(string))
	check("Tags", got.Tags["note"])
	check("Breadcrumb message", got.Breadcrumbs[0].Message)
	check("Breadcrumb data", got.Breadcrumbs[0].Data["a"].(string))
	if got.Contexts["wallet"]["count"] != 3 {
		t.Errorf("non-string values must be untouched, got %v", got.Contexts["wallet"]["count"])
	}
}

func TestScrubEvent_NilEvent(t *testing.T) {
	if got := ScrubEvent(nil, nil); got != nil {
		t.Errorf("expected nil, got %+v", got)
	}
}

func TestClientOptions(t *testing.T) {
	o := clientOptions(Options{DSN: "https://k@example.invalid/1", Environment: "ci", Service: "core-api"})
	if o.BeforeSend == nil {
		t.Error("BeforeSend must be set so events are scrubbed")
	}
	if o.Environment != "ci" {
		t.Errorf("Environment = %q", o.Environment)
	}
}

// captureHub returns a hub whose client has no transport (empty DSN) and
// records the event as it would leave BeforeSend.
func captureHub(t *testing.T) (*sentrygo.Hub, *[]*sentrygo.Event) {
	t.Helper()
	var events []*sentrygo.Event
	opts := clientOptions(Options{})
	opts.Dsn = ""
	inner := opts.BeforeSend
	opts.BeforeSend = func(e *sentrygo.Event, h *sentrygo.EventHint) *sentrygo.Event {
		events = append(events, inner(e, h))
		return nil
	}
	client, err := sentrygo.NewClient(opts)
	if err != nil {
		t.Fatalf("NewClient: %v", err)
	}
	return sentrygo.NewHub(client, sentrygo.NewScope()), &events
}

func TestReportPanic_TagsAndRedacts(t *testing.T) {
	hub, events := captureHub(t)

	reportPanic(hub, "boom for "+evmAddr, "req-12345678", "/v1/items/:id")

	if len(*events) != 1 {
		t.Fatalf("expected 1 event, got %d", len(*events))
	}
	ev := (*events)[0]
	if ev.Tags["request_id"] != "req-12345678" {
		t.Errorf("request_id tag = %q", ev.Tags["request_id"])
	}
	if ev.Tags["route"] != "/v1/items/:id" {
		t.Errorf("route tag = %q", ev.Tags["route"])
	}
	if ev.Request != nil {
		t.Error("event must carry no request data")
	}
	text := ev.Message
	for _, e := range ev.Exception {
		text += " " + e.Value
	}
	if strings.Contains(text, evmAddr) {
		t.Errorf("event text not redacted: %q", text)
	}
	if !strings.Contains(text, "[REDACTED_CRYPTO_ADDRESS]") {
		t.Errorf("event text should contain the redaction marker: %q", text)
	}
}

// A captured event that carries a request (body, headers, cookies) leaves the
// client without any of it (FR-056).
func TestClient_StripsRequestFromCapturedEvents(t *testing.T) {
	hub, events := captureHub(t)

	hub.CaptureEvent(&sentrygo.Event{
		Message: "failed for " + evmAddr,
		Request: &sentrygo.Request{
			URL:     "https://api.example.test/v1/crypto/balances",
			Data:    `{"address":"` + evmAddr + `"}`,
			Headers: map[string]string{"Authorization": "Bearer secret"},
			Cookies: "session=abc",
		},
	})

	if len(*events) != 1 {
		t.Fatalf("expected 1 event, got %d", len(*events))
	}
	ev := (*events)[0]
	if ev.Request != nil {
		t.Errorf("request data must be stripped, got %+v", ev.Request)
	}
	if strings.Contains(ev.Message, evmAddr) {
		t.Errorf("message not redacted: %q", ev.Message)
	}
}

func TestReportPanic_NoopWhenDisabled(t *testing.T) {
	// A hub without a client is what the default hub is when Init was skipped.
	reportPanic(sentrygo.NewHub(nil, sentrygo.NewScope()), "boom", "r", "/x")
	reportPanic(nil, "boom", "r", "/x")
	ReportPanic("boom", "r", "/x") // default hub, no client: must not panic
}

func TestScrubEvent_NestedMapsAndSlices(t *testing.T) {
	ev := &sentrygo.Event{
		Contexts: map[string]sentrygo.Context{
			"extra": {
				"raw": "addr " + evmAddr,
				"nested": map[string]any{
					"items": []any{"ok", "wallet " + evmAddr},
				},
				"str_slice": []string{evmAddr},
			},
		},
		Breadcrumbs: []*sentrygo.Breadcrumb{
			{
				Message: "crumb " + evmAddr,
				Data: map[string]any{
					"nested": map[string]any{"addr": evmAddr},
				},
			},
		},
	}

	got := ScrubEvent(ev, nil)
	ctx := got.Contexts["extra"]
	if strings.Contains(ctx["raw"].(string), evmAddr) {
		t.Errorf("Contexts[extra][raw] not redacted: %v", ctx["raw"])
	}
	nested := ctx["nested"].(map[string]any)
	items := nested["items"].([]any)
	if strings.Contains(items[1].(string), evmAddr) {
		t.Errorf("nested slice item not redacted: %v", items[1])
	}
	strSlice := ctx["str_slice"].([]string)
	if strings.Contains(strSlice[0], evmAddr) {
		t.Errorf("Contexts[extra][str_slice] not redacted: %v", strSlice[0])
	}
	if strings.Contains(got.Breadcrumbs[0].Data["nested"].(map[string]any)["addr"].(string), evmAddr) {
		t.Errorf("breadcrumb nested map not redacted")
	}
}
