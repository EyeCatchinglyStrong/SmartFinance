package middleware

import (
	"errors"
	"log/slog"
	"net/http"
	"runtime/debug"
	"sync/atomic"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
)

// PanicReporter receives panics that end in a 500 response. route is the URL
// template (for example /v1/items/:id), never the concrete URL.
type PanicReporter func(rec any, requestID, route string)

var panicReporter atomic.Pointer[PanicReporter]

// SetPanicReporter registers the reporter that Recovery calls for unhandled
// panics. Pass nil to remove it. Typed errors that map to 4xx are not reported.
func SetPanicReporter(r PanicReporter) {
	if r == nil {
		panicReporter.Store(nil)
		return
	}
	panicReporter.Store(&r)
}

// Recovery returns middleware that catches panics, logging stack traces securely and returning RFC 7807 documents.
func Recovery() gin.HandlerFunc {
	return func(c *gin.Context) {
		defer func() {
			if r := recover(); r != nil {
				reqID := controllers.GetRequestID(c)

				if err, ok := r.(error); ok {
					var valErr *exceptions.ValidationError
					var nfErr *exceptions.NotFoundError
					var confErr *exceptions.ConflictError
					var unauthErr *exceptions.UnauthorizedError
					var forbErr *exceptions.ForbiddenError
					var methodErr *exceptions.MethodNotAllowedError
					var maxBytesErr *http.MaxBytesError

					switch {
					case errors.As(err, &valErr):
						controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed", valErr.Message, valErr.InvalidParams)
						c.Abort()
						return
					case errors.As(err, &nfErr):
						controllers.RenderProblem(c, http.StatusNotFound, "not-found", nfErr.Message, nil)
						c.Abort()
						return
					case errors.As(err, &confErr):
						controllers.RenderProblem(c, http.StatusConflict, "conflict", confErr.Message, nil)
						c.Abort()
						return
					case errors.As(err, &unauthErr):
						controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", unauthErr.Message, nil)
						c.Abort()
						return
					case errors.As(err, &forbErr):
						controllers.RenderProblem(c, http.StatusForbidden, "forbidden", forbErr.Message, nil)
						c.Abort()
						return
					case errors.As(err, &methodErr):
						controllers.RenderProblem(c, http.StatusMethodNotAllowed, "method-not-allowed", methodErr.Message, nil)
						c.Abort()
						return
					case errors.As(err, &maxBytesErr):
						controllers.RenderProblem(c, http.StatusRequestEntityTooLarge, "payload-too-large", "request body exceeds maximum allowed size", nil)
						c.Abort()
						return
					}
				}

				// Log stack trace securely to slog without leaking to HTTP response
				slog.Error("unhandled panic recovered in HTTP pipeline",
					"error", r,
					"request_id", reqID,
					"path", c.Request.URL.Path,
					"stack", string(debug.Stack()),
				)
				if rep := panicReporter.Load(); rep != nil {
					(*rep)(r, reqID, c.FullPath())
				}
				controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "", nil)
				c.Abort()
			}
		}()

		c.Next()
	}
}
