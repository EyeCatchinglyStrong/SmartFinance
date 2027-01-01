package v1_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

type fakeJobs struct {
	gotCaller classify.Caller
	gotReq    classify.Request
}

func (f *fakeJobs) Create(_ context.Context, caller classify.Caller, req classify.Request) (*classify.JobStatus, error) {
	f.gotCaller, f.gotReq = caller, req
	return &classify.JobStatus{JobID: "job-1", Status: classify.JobQueued, Predictions: []classify.Prediction{}}, nil
}

func (f *fakeJobs) Get(_ context.Context, caller classify.Caller, jobID string) (*classify.JobStatus, error) {
	if caller.DeviceID != "owner" {
		return nil, exceptions.NewNotFoundError("classify job", "no such job")
	}
	return &classify.JobStatus{JobID: jobID, Status: classify.JobDone, Predictions: []classify.Prediction{}}, nil
}

func jobsRouter(uc v1.ClassifyJobsExecutor) *gin.Engine {
	gin.SetMode(gin.TestMode)
	ctrl := v1.NewClassifyJobsController(uc)
	r := gin.New()
	r.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	g := r.Group("/v1", func(c *gin.Context) {
		if d := c.GetHeader("X-Test-Device"); d != "" {
			c.Set("device_id", d)
		}
	})
	g.POST("/classify/jobs", ctrl.Create)
	g.GET("/classify/jobs/:job_id", ctrl.Get)
	return r
}

func TestClassifyJobsController(t *testing.T) {
	uc := &fakeJobs{}
	r := jobsRouter(uc)

	do := func(method, path, device, body string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Idempotency-Key", "k1")
		if device != "" {
			req.Header.Set("X-Test-Device", device)
		}
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		return w
	}

	w := do(http.MethodPost, "/v1/classify/jobs", "owner", `{"taxonomy_version":1,"items":[]}`)
	if w.Code != http.StatusAccepted {
		t.Fatalf("POST = %d: %s", w.Code, w.Body.String())
	}
	if loc := w.Header().Get("Location"); loc != "/v1/classify/jobs/job-1" {
		t.Errorf("Location = %q", loc)
	}
	if uc.gotCaller.DeviceID != "owner" || uc.gotReq.IdempotencyKey != "k1" {
		t.Errorf("caller %+v, key %q", uc.gotCaller, uc.gotReq.IdempotencyKey)
	}

	if w := do(http.MethodGet, "/v1/classify/jobs/job-1", "owner", ""); w.Code != http.StatusOK {
		t.Errorf("owner GET = %d", w.Code)
	}
	if w := do(http.MethodGet, "/v1/classify/jobs/job-1", "other", ""); w.Code != http.StatusNotFound {
		t.Errorf("other device GET = %d, want 404", w.Code)
	}
	for _, m := range []struct{ method, path string }{
		{http.MethodPost, "/v1/classify/jobs"},
		{http.MethodGet, "/v1/classify/jobs/job-1"},
	} {
		if w := do(m.method, m.path, "", `{}`); w.Code != http.StatusUnauthorized {
			t.Errorf("%s without device = %d, want 401", m.method, w.Code)
		}
	}
}
