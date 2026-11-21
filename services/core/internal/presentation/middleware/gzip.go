package middleware

import (
	"bytes"
	"compress/gzip"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"
)

const GzipMinBytes = 1024

type gzipBufferWriter struct {
	gin.ResponseWriter
	buf    bytes.Buffer
	status int
}

func (w *gzipBufferWriter) WriteHeader(code int) {
	w.status = code
}

func (w *gzipBufferWriter) Write(p []byte) (int, error) {
	return w.buf.Write(p)
}

func (w *gzipBufferWriter) WriteString(s string) (int, error) {
	return w.buf.WriteString(s)
}

// GzipJSON compresses JSON responses larger than 1 KB when the client sends Accept-Encoding: gzip.
func GzipJSON() gin.HandlerFunc {
	return func(c *gin.Context) {
		if !strings.Contains(c.GetHeader("Accept-Encoding"), "gzip") {
			c.Next()
			return
		}
		bw := &gzipBufferWriter{
			ResponseWriter: c.Writer,
			status:         http.StatusOK,
		}
		c.Writer = bw
		c.Next()

		body := bw.buf.Bytes()
		ct := bw.Header().Get("Content-Type")
		if len(body) > GzipMinBytes && strings.Contains(ct, "application/json") && bw.Header().Get("Content-Encoding") == "" {
			bw.Header().Set("Content-Encoding", "gzip")
			bw.Header().Add("Vary", "Accept-Encoding")
			bw.Header().Del("Content-Length")
			bw.ResponseWriter.WriteHeader(bw.status)
			gz := gzip.NewWriter(bw.ResponseWriter)
			_, _ = gz.Write(body)
			_ = gz.Close()
			return
		}
		bw.ResponseWriter.WriteHeader(bw.status)
		if len(body) > 0 {
			_, _ = bw.ResponseWriter.Write(body)
		}
	}
}
