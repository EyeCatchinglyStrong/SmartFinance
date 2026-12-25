package v1_test

import (
	"bytes"
	"context"
	"encoding/json"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"net/textproto"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/voice"
)

type fakeVoiceUC struct {
	resp  *voice.LabelResponse
	err   error
	got   voice.LabelRequest
	audio *voice.Audio
	calls int
}

func (f *fakeVoiceUC) Execute(_ context.Context, req voice.LabelRequest, audio *voice.Audio, _ string) (*voice.LabelResponse, error) {
	f.calls++
	f.got = req
	f.audio = audio
	return f.resp, f.err
}

func voiceOK() *voice.LabelResponse {
	return &voice.LabelResponse{
		Transcript: "صد و بیست اسنپ",
		Outcome:    "matched",
		Proposals: []voice.Proposal{{
			RowID: "row-1", CategoryID: "transport.ride_hailing", Confidence: 0.93,
		}},
		Level: "llm",
	}
}

func voiceRouter(uc v1.VoiceLabeller, authed bool) *gin.Engine {
	return limitedVoiceRouter(uc, nil, authed)
}

func limitedVoiceRouter(uc v1.VoiceLabeller, limiter v1.DeviceLimiter, authed bool) *gin.Engine {
	r := gin.New()
	r.Use(middleware.Recovery())
	r.Use(middleware.MaxBodyBytesWithOverrides(middleware.DefaultMaxBodyBytes, map[string]int64{
		"/v1/voice/label": v1.VoiceMaxBodyBytes,
	}))
	if authed {
		r.Use(func(c *gin.Context) { c.Set("device_id", "dev-1"); c.Next() })
	}
	r.POST("/v1/voice/label", v1.NewVoiceController(uc, limiter).Label)
	return r
}

// voiceBody builds the multipart body the contract describes: a JSON "request"
// part and an optional binary "audio" part.
func voiceBody(t *testing.T, requestJSON string, audio []byte, audioType string) (*bytes.Buffer, string) {
	t.Helper()
	buf := &bytes.Buffer{}
	w := multipart.NewWriter(buf)
	if requestJSON != "" {
		h := make(textproto.MIMEHeader)
		h.Set("Content-Disposition", `form-data; name="request"`)
		h.Set("Content-Type", "application/json")
		part, err := w.CreatePart(h)
		if err != nil {
			t.Fatalf("CreatePart: %v", err)
		}
		if _, err := part.Write([]byte(requestJSON)); err != nil {
			t.Fatalf("write request part: %v", err)
		}
	}
	if audio != nil {
		h := make(textproto.MIMEHeader)
		h.Set("Content-Disposition", `form-data; name="audio"; filename="phrase.m4a"`)
		h.Set("Content-Type", audioType)
		part, err := w.CreatePart(h)
		if err != nil {
			t.Fatalf("CreatePart: %v", err)
		}
		if _, err := part.Write(audio); err != nil {
			t.Fatalf("write audio part: %v", err)
		}
	}
	if err := w.Close(); err != nil {
		t.Fatalf("Close: %v", err)
	}
	return buf, w.FormDataContentType()
}

const voiceRequestJSON = `{"transcript":"صد و بیست اسنپ","locale":"fa","taxonomy_version":3,` +
	`"candidates":[{"row_id":"row-1","amount_minor":"1235000","currency":"IRR","direction":"debit",` +
	`"occurred_at":"2026-12-06T10:15:00Z","merchant_display":"اسنپ","label_source":"none"}]}`

func TestVoiceControllerTranscriptOnly(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	body, contentType := voiceBody(t, voiceRequestJSON, nil, "")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("code = %d: %s", w.Code, w.Body.String())
	}
	if uc.audio != nil {
		t.Error("audio passed for a transcript-only request")
	}
	if uc.got.TaxonomyVersion != 3 || len(uc.got.Candidates) != 1 {
		t.Errorf("request decoded as %+v", uc.got)
	}
	if uc.got.Candidates[0].AmountMinor != "1235000" {
		t.Errorf("amount = %q, want the decimal string untouched", uc.got.Candidates[0].AmountMinor)
	}
	var got voice.LabelResponse
	if err := json.Unmarshal(w.Body.Bytes(), &got); err != nil {
		t.Fatalf("response is not JSON: %v", err)
	}
	if got.Outcome != "matched" || len(got.Proposals) != 1 {
		t.Errorf("response = %+v", got)
	}
}

func TestVoiceControllerReadsAudioPart(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	// A parameterized media type, as browsers and the Flutter recorder send it.
	body, contentType := voiceBody(t, voiceRequestJSON, []byte{0x1, 0x2, 0x3, 0x4}, "audio/webm; codecs=opus")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("code = %d: %s", w.Code, w.Body.String())
	}
	if uc.audio == nil {
		t.Fatal("audio not read")
	}
	if len(uc.audio.Bytes) != 4 {
		t.Errorf("audio = %d bytes, want 4", len(uc.audio.Bytes))
	}
	if uc.audio.MimeType != "audio/webm" {
		t.Errorf("mime = %q, want the parameters dropped", uc.audio.MimeType)
	}
}

func TestVoiceControllerRequiresAuth(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	body, contentType := voiceBody(t, voiceRequestJSON, nil, "")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, false).ServeHTTP(w, req)

	if w.Code != http.StatusUnauthorized {
		t.Fatalf("code = %d, want 401", w.Code)
	}
	if uc.calls != 0 {
		t.Error("an unauthenticated request reached the use case")
	}
}

func TestVoiceControllerRejectsNonMultipart(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", bytes.NewBufferString(voiceRequestJSON))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusUnsupportedMediaType {
		t.Fatalf("code = %d, want 415", w.Code)
	}
	if uc.calls != 0 {
		t.Error("a non-multipart body reached the use case")
	}
}

func TestVoiceControllerRejectsMissingRequestPart(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	body, contentType := voiceBody(t, "", []byte{1}, "audio/m4a")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusUnprocessableEntity {
		t.Fatalf("code = %d, want 422", w.Code)
	}
}

func TestVoiceControllerRejectsUnknownFields(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	// additionalProperties: false in the contract, so a stray field is a 422 and
	// not silently ignored.
	body, contentType := voiceBody(t, `{"taxonomy_version":3,"candidates":[],"surprise":1}`, nil, "")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusUnprocessableEntity {
		t.Fatalf("code = %d, want 422", w.Code)
	}
	if uc.calls != 0 {
		t.Error("an unknown field reached the use case")
	}
}

func TestVoiceControllerMapsUseCaseErrors(t *testing.T) {
	gin.SetMode(gin.TestMode)
	cases := []struct {
		name string
		err  error
		want int
	}{
		{"audio too large", voice.ErrAudioTooLarge, http.StatusRequestEntityTooLarge},
		{"ai unavailable", voice.ErrVoiceUnavailable, http.StatusServiceUnavailable},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			uc := &fakeVoiceUC{err: tc.err}
			body, contentType := voiceBody(t, voiceRequestJSON, nil, "")
			req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
			req.Header.Set("Content-Type", contentType)
			w := httptest.NewRecorder()
			voiceRouter(uc, true).ServeHTTP(w, req)
			if w.Code != tc.want {
				t.Fatalf("code = %d, want %d: %s", w.Code, tc.want, w.Body.String())
			}
			if ct := w.Header().Get("Content-Type"); ct == "" {
				t.Error("no content type on the problem response")
			}
		})
	}
}

func TestVoiceControllerRejectsBodyOverTheRouteLimit(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	// Over the voice route's own limit, which is larger than the default.
	body, contentType := voiceBody(t, voiceRequestJSON, make([]byte, v1.VoiceMaxBodyBytes+1024), "audio/m4a")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("code = %d, want 413", w.Code)
	}
	if uc.calls != 0 {
		t.Error("an oversized body reached the use case")
	}
}

func TestVoiceControllerAcceptsAudioOverTheDefaultBodyLimit(t *testing.T) {
	gin.SetMode(gin.TestMode)
	uc := &fakeVoiceUC{resp: voiceOK()}
	// A 1 MiB recording plus the JSON part does not fit in the default 1 MiB
	// body limit; the route override is what makes this request possible.
	body, contentType := voiceBody(t, voiceRequestJSON, make([]byte, voice.MaxAudioBytes), "audio/m4a")

	req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
	req.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	voiceRouter(uc, true).ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("code = %d, want 200: %s", w.Code, w.Body.String())
	}
	if uc.audio == nil || len(uc.audio.Bytes) != voice.MaxAudioBytes {
		t.Error("the full recording did not reach the use case")
	}
}

type fakeVoiceLimiter struct {
	allow bool
	retry time.Duration
	got   []string
}

func (f *fakeVoiceLimiter) Allow(deviceID string) (bool, time.Duration) {
	f.got = append(f.got, deviceID)
	return f.allow, f.retry
}

func TestVoiceControllerLimitsEachDevice(t *testing.T) {
	gin.SetMode(gin.TestMode)
	cases := []struct {
		name      string
		allow     bool
		want      int
		wantCalls int
		wantRetry string
	}{
		{"within the limit", true, http.StatusOK, 1, ""},
		{"over the limit", false, http.StatusTooManyRequests, 0, "91"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			uc := &fakeVoiceUC{resp: voiceOK()}
			limiter := &fakeVoiceLimiter{allow: tc.allow, retry: 90*time.Second + time.Millisecond}
			body, contentType := voiceBody(t, voiceRequestJSON, nil, "")
			req := httptest.NewRequest(http.MethodPost, "/v1/voice/label", body)
			req.Header.Set("Content-Type", contentType)
			w := httptest.NewRecorder()
			limitedVoiceRouter(uc, limiter, true).ServeHTTP(w, req)

			if w.Code != tc.want || uc.calls != tc.wantCalls {
				t.Fatalf("code = %d with %d calls, want %d with %d", w.Code, uc.calls, tc.want, tc.wantCalls)
			}
			if got := w.Header().Get("Retry-After"); got != tc.wantRetry {
				t.Errorf("Retry-After = %q, want %q", got, tc.wantRetry)
			}
			if len(limiter.got) != 1 || limiter.got[0] != "dev-1" {
				t.Errorf("limited by %v, want the device", limiter.got)
			}
		})
	}
}
