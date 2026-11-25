package v1_test

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

type fakeDictionary struct {
	since int64
	token string
	inm   string
	res   *classify.DictionaryResult
	err   error
}

func (f *fakeDictionary) Get(_ context.Context, since int64, token, inm string) (*classify.DictionaryResult, error) {
	f.since, f.token, f.inm = since, token, inm
	return f.res, f.err
}

func dictRouter(f *fakeDictionary, authed bool) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	r.Use(func(c *gin.Context) {
		if authed {
			c.Set("device_id", "dev-1")
		}
		c.Next()
	})
	r.GET("/v1/catalog/merchant-dictionary", v1.NewCatalogDictionaryController(f).Get)
	return r
}

func getDict(r *gin.Engine, query, inm string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodGet, "/v1/catalog/merchant-dictionary"+query, nil)
	if inm != "" {
		req.Header.Set("If-None-Match", inm)
	}
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	return w
}

func TestDictionaryController_OKSendsBodyAndETag(t *testing.T) {
	f := &fakeDictionary{res: &classify.DictionaryResult{Body: []byte(`{"dictionary_version":5,"next_page_token":null,"entries":[]}`), ETag: `"abc"`}}
	w := getDict(dictRouter(f, true), "?since=3&page_token=tok", `"old"`)

	if w.Code != http.StatusOK {
		t.Fatalf("status = %d: %s", w.Code, w.Body.String())
	}
	if f.since != 3 || f.token != "tok" || f.inm != `"old"` {
		t.Errorf("args = %d %q %q", f.since, f.token, f.inm)
	}
	if w.Header().Get("ETag") != `"abc"` || w.Body.String() != string(f.res.Body) {
		t.Errorf("etag = %q, body = %s", w.Header().Get("ETag"), w.Body.String())
	}
}

func TestDictionaryController_SinceDefaultsToZero(t *testing.T) {
	f := &fakeDictionary{res: &classify.DictionaryResult{Body: []byte(`{}`), ETag: `"a"`}}
	getDict(dictRouter(f, true), "", "")
	if f.since != 0 {
		t.Errorf("since = %d", f.since)
	}
}

func TestDictionaryController_NotModifiedIs304WithoutBody(t *testing.T) {
	f := &fakeDictionary{res: &classify.DictionaryResult{ETag: `"abc"`, NotModified: true}}
	w := getDict(dictRouter(f, true), "", `"abc"`)
	if w.Code != http.StatusNotModified || w.Body.Len() != 0 || w.Header().Get("ETag") != `"abc"` {
		t.Fatalf("status = %d, body = %q, etag = %q", w.Code, w.Body.String(), w.Header().Get("ETag"))
	}
}

func TestDictionaryController_BadSinceIs422(t *testing.T) {
	f := &fakeDictionary{}
	for _, q := range []string{"?since=abc", "?since=-1", "?since=1.5"} {
		if w := getDict(dictRouter(f, true), q, ""); w.Code != http.StatusUnprocessableEntity {
			t.Errorf("%s: status = %d", q, w.Code)
		}
	}
}

func TestDictionaryController_ErrorsMapToProblems(t *testing.T) {
	cases := []struct {
		err  error
		want int
	}{
		{classify.ErrDictionaryUnavailable, http.StatusServiceUnavailable},
		{exceptions.NewConflictError("changed"), http.StatusConflict},
		{exceptions.NewValidationError("bad", exceptions.InvalidParam{Name: "page_token", Reason: "x"}), http.StatusUnprocessableEntity},
		{errors.New("boom"), http.StatusInternalServerError},
	}
	for _, tc := range cases {
		w := getDict(dictRouter(&fakeDictionary{err: tc.err}, true), "", "")
		if w.Code != tc.want || w.Header().Get("Content-Type") != "application/problem+json" {
			t.Errorf("%v: status = %d, content type = %q, want %d", tc.err, w.Code, w.Header().Get("Content-Type"), tc.want)
		}
	}
}

func TestDictionaryController_RequiresIdentity(t *testing.T) {
	if w := getDict(dictRouter(&fakeDictionary{}, false), "", ""); w.Code != http.StatusUnauthorized {
		t.Errorf("status = %d, want 401", w.Code)
	}
}
