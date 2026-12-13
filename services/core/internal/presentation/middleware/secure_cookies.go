package middleware

import (
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"
)

// SecureCookies enforces the Secure attribute on every Set-Cookie header emitted
// by core-api whenever the request arrived over HTTPS (X-Forwarded-Proto=https)
// or the service runs with APP_ENV=production (019 T006, rubric #34).
func SecureCookies(appEnv string) gin.HandlerFunc {
	forceByEnv := strings.EqualFold(strings.TrimSpace(appEnv), "production")
	return func(c *gin.Context) {
		if forceByEnv || isForwardedHTTPS(c.Request) {
			c.Writer = &secureCookieWriter{ResponseWriter: c.Writer}
		}
		c.Next()
	}
}

func isForwardedHTTPS(r *http.Request) bool {
	if r == nil {
		return false
	}
	if r.TLS != nil {
		return true
	}
	proto := r.Header.Get("X-Forwarded-Proto")
	if proto == "" {
		return false
	}
	first, _, _ := strings.Cut(proto, ",")
	return strings.EqualFold(strings.TrimSpace(first), "https")
}

type secureCookieWriter struct {
	gin.ResponseWriter
	patched bool
}

func (w *secureCookieWriter) WriteHeader(statusCode int) {
	w.ensureSecureCookies()
	w.ResponseWriter.WriteHeader(statusCode)
}

func (w *secureCookieWriter) WriteHeaderNow() {
	w.ensureSecureCookies()
	w.ResponseWriter.WriteHeaderNow()
}

func (w *secureCookieWriter) Write(b []byte) (int, error) {
	w.ensureSecureCookies()
	return w.ResponseWriter.Write(b)
}

func (w *secureCookieWriter) WriteString(s string) (int, error) {
	w.ensureSecureCookies()
	return w.ResponseWriter.WriteString(s)
}

func (w *secureCookieWriter) ensureSecureCookies() {
	if w.patched {
		return
	}
	w.patched = true
	hdr := w.Header()
	cookies := hdr["Set-Cookie"]
	if len(cookies) == 0 {
		return
	}
	for i, raw := range cookies {
		if !hasCookieAttr(raw, "secure") {
			cookies[i] = raw + "; Secure"
		}
	}
}

func hasCookieAttr(setCookie, attr string) bool {
	parts := strings.Split(setCookie, ";")
	// parts[0] is name=value; attributes start at index 1.
	for _, p := range parts[1:] {
		if strings.EqualFold(strings.TrimSpace(p), attr) {
			return true
		}
	}
	return false
}
