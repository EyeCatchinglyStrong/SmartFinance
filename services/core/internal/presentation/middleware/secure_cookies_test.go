package middleware_test

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

func TestSecureCookiesMiddleware(t *testing.T) {
	gin.SetMode(gin.TestMode)

	tests := []struct {
		name           string
		env            string
		forwardedProto string
		cookieSecure   bool
		wantSecure     bool
	}{
		{
			name:           "production env forces Secure on insecure cookie",
			env:            "production",
			forwardedProto: "",
			cookieSecure:   false,
			wantSecure:     true,
		},
		{
			name:           "X-Forwarded-Proto https forces Secure in staging",
			env:            "staging",
			forwardedProto: "https",
			cookieSecure:   false,
			wantSecure:     true,
		},
		{
			name:           "X-Forwarded-Proto HTTPS case-insensitive and comma list",
			env:            "local",
			forwardedProto: "HTTPS, http",
			cookieSecure:   false,
			wantSecure:     true,
		},
		{
			name:           "already Secure cookie is not duplicated",
			env:            "production",
			forwardedProto: "https",
			cookieSecure:   true,
			wantSecure:     true,
		},
		{
			name:           "local http preserves insecure cookie when handler sets false",
			env:            "local",
			forwardedProto: "http",
			cookieSecure:   false,
			wantSecure:     false,
		},
		{
			name:           "local http preserves Secure cookie when handler sets true",
			env:            "local",
			forwardedProto: "http",
			cookieSecure:   true,
			wantSecure:     true,
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			r := gin.New()
			r.Use(middleware.SecureCookies(tc.env))
			r.GET("/cookie", func(c *gin.Context) {
				c.SetSameSite(http.SameSiteStrictMode)
				c.SetCookie("sf_test_cookie", "val", 3600, "/", "", tc.cookieSecure, true)
				c.Status(http.StatusNoContent)
			})

			req := httptest.NewRequest(http.MethodGet, "/cookie", nil)
			if tc.forwardedProto != "" {
				req.Header.Set("X-Forwarded-Proto", tc.forwardedProto)
			}
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			require.Equal(t, http.StatusNoContent, w.Code)
			cookies := w.Result().Cookies()
			require.Len(t, cookies, 1)
			require.Equal(t, tc.wantSecure, cookies[0].Secure)
			require.True(t, cookies[0].HttpOnly)

			raw := w.Header().Get("Set-Cookie")
			if tc.wantSecure {
				require.Equal(t, 1, strings.Count(strings.ToLower(raw), "; secure"), "expected exactly one Secure attribute in %q", raw)
			}
		})
	}
}
