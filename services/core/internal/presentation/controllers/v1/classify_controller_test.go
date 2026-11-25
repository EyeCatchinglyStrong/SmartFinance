package v1_test

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strconv"
	"testing"
	"time"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"
	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

type fakeClassify struct {
	caller classify.Caller
	req    classify.Request
	res    *classify.Result
	err    error
	calls  int
}

func (f *fakeClassify) Execute(_ context.Context, caller classify.Caller, req classify.Request) (*classify.Result, error) {
	f.calls++
	f.caller, f.req = caller, req
	return f.res, f.err
}

const classifyBody = `{"taxonomy_version":1,"items":[{"item_id":"a1","merchant_text":"synthetic shop","merchant_key":"synthetic shop","direction":"debit","amount_bucket":5,"bank_id":"bank-saman","txn_type":"purchase"}]}`

func classifyRouter(f *fakeClassify, deviceID, userID string, guest bool) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	r.Use(func(c *gin.Context) {
		if deviceID != "" {
			c.Set("device_id", deviceID)
		}
		if userID != "" {
			c.Set("user_id", userID)
		}
		c.Set("is_guest", guest)
		c.Next()
	})
	r.POST("/v1/classify", v1.NewClassifyController(f).Classify)
	return r
}

func postClassify(r *gin.Engine, key, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/classify", bytes.NewBufferString(body))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")
	if key != "" {
		req.Header.Set("Idempotency-Key", key)
	}
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	return w
}

func okResult() *classify.Result {
	cat := "food.groceries"
	resp := classify.Response{Predictions: []classify.Prediction{{ItemID: "a1", CategoryID: &cat, Confidence: 0.91, Level: "retrieval", ModelID: "m@1"}}}
	body, _ := json.Marshal(resp)
	return &classify.Result{Response: resp, Body: body, Remaining: 299}
}

func TestClassifyController_OKPassesCallerAndRequest(t *testing.T) {
	f := &fakeClassify{res: okResult()}
	w := postClassify(classifyRouter(f, "dev-1", "user-1", false), "key-1", classifyBody)

	if w.Code != http.StatusOK {
		t.Fatalf("status = %d: %s", w.Code, w.Body.String())
	}
	if f.caller.DeviceID != "dev-1" || f.caller.UserID != "user-1" || f.caller.Guest {
		t.Errorf("caller = %+v", f.caller)
	}
	if f.req.IdempotencyKey != "key-1" || f.req.TaxonomyVersion != 1 || len(f.req.Items) != 1 || f.req.Items[0].ItemID != "a1" {
		t.Errorf("request = %+v", f.req)
	}
	if got := w.Header().Get("RateLimit-Remaining"); got != "299" {
		t.Errorf("RateLimit-Remaining = %q", got)
	}
	if !bytes.Equal(w.Body.Bytes(), f.res.Body) {
		t.Errorf("body is not the use case's exact bytes:\n got %s\nwant %s", w.Body.String(), f.res.Body)
	}
}

func TestClassifyController_GuestHasNoUser(t *testing.T) {
	f := &fakeClassify{res: okResult()}
	postClassify(classifyRouter(f, "dev-1", "", true), "key-1", classifyBody)
	if !f.caller.Guest || f.caller.UserID != "" {
		t.Errorf("caller = %+v, want guest without user", f.caller)
	}
}

func TestClassifyController_NoDeviceIs401(t *testing.T) {
	f := &fakeClassify{res: okResult()}
	w := postClassify(classifyRouter(f, "", "", false), "key-1", classifyBody)
	if w.Code != http.StatusUnauthorized || f.calls != 0 {
		t.Fatalf("status = %d, calls = %d", w.Code, f.calls)
	}
	if ct := w.Header().Get("Content-Type"); ct != "application/problem+json" {
		t.Errorf("content type = %q", ct)
	}
}

func TestClassifyController_UnknownFieldIs422(t *testing.T) {
	f := &fakeClassify{res: okResult()}
	w := postClassify(classifyRouter(f, "dev-1", "u", false), "key-1", `{"taxonomy_version":1,"items":[],"surprise":true}`)
	if w.Code != http.StatusUnprocessableEntity || f.calls != 0 {
		t.Fatalf("status = %d, calls = %d: %s", w.Code, f.calls, w.Body.String())
	}
}

func TestClassifyController_UseCaseErrorsMapToProblems(t *testing.T) {
	cases := []struct {
		name string
		err  error
		want int
	}{
		{"validation", exceptions.NewValidationError("bad", exceptions.InvalidParam{Name: "items", Reason: "x"}), http.StatusUnprocessableEntity},
		{"idempotency conflict", exceptions.NewConflictError("key reused"), http.StatusConflict},
		{"internal", context.DeadlineExceeded, http.StatusInternalServerError},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			f := &fakeClassify{err: tc.err}
			w := postClassify(classifyRouter(f, "dev-1", "u", false), "key-1", classifyBody)
			if w.Code != tc.want {
				t.Fatalf("status = %d, want %d: %s", w.Code, tc.want, w.Body.String())
			}
			if ct := w.Header().Get("Content-Type"); ct != "application/problem+json" {
				t.Errorf("content type = %q", ct)
			}
		})
	}
}

func TestClassifyController_QuotaExceededIs429WithRetryAfter(t *testing.T) {
	f := &fakeClassify{err: &classify.QuotaExceededError{Limit: 300, Remaining: 4, RetryAfter: 90*time.Minute + 10*time.Second}}
	w := postClassify(classifyRouter(f, "dev-1", "u", false), "key-1", classifyBody)

	if w.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d: %s", w.Code, w.Body.String())
	}
	if got := w.Header().Get("Retry-After"); got != strconv.Itoa(90*60+10) {
		t.Errorf("Retry-After = %q", got)
	}
	if got := w.Header().Get("RateLimit-Limit"); got != "300" {
		t.Errorf("RateLimit-Limit = %q", got)
	}
	if got := w.Header().Get("RateLimit-Remaining"); got != "4" {
		t.Errorf("RateLimit-Remaining = %q", got)
	}
}

func TestClassifyController_ResponsesConformToOpenAPI(t *testing.T) {
	loader := openapi3.NewLoader()
	loader.IsExternalRefsAllowed = true
	doc, err := loader.LoadFromFile(findOpenAPIFile(t))
	if err != nil {
		t.Fatalf("load openapi: %v", err)
	}
	oaRouter, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("openapi router: %v", err)
	}

	cases := []struct {
		name string
		f    *fakeClassify
		want int
	}{
		{"200", &fakeClassify{res: okResult()}, http.StatusOK},
		{"409", &fakeClassify{err: exceptions.NewConflictError("key reused")}, http.StatusConflict},
		{"422", &fakeClassify{err: exceptions.NewValidationError("bad", exceptions.InvalidParam{Name: "items", Reason: "x"})}, http.StatusUnprocessableEntity},
		{"429", &fakeClassify{err: &classify.QuotaExceededError{Limit: 150, Remaining: 0, RetryAfter: time.Hour}}, http.StatusTooManyRequests},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/classify", bytes.NewBufferString(classifyBody))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")
			req.Header.Set("Idempotency-Key", "key-1")
			w := httptest.NewRecorder()
			classifyRouter(tc.f, "dev-1", "u", false).ServeHTTP(w, req)
			if w.Code != tc.want {
				t.Fatalf("status = %d, want %d: %s", w.Code, tc.want, w.Body.String())
			}
			route, pathParams, err := oaRouter.FindRoute(req)
			if err != nil {
				t.Fatalf("route: %v", err)
			}
			in := &openapi3filter.ResponseValidationInput{
				RequestValidationInput: &openapi3filter.RequestValidationInput{Request: req, PathParams: pathParams, Route: route},
				Status:                 w.Code,
				Header:                 w.Header(),
				Body:                   ioNopCloser(w.Body.Bytes()),
			}
			if err := openapi3filter.ValidateResponse(context.Background(), in); err != nil {
				t.Errorf("response does not conform to openapi: %v", err)
			}
		})
	}
}
