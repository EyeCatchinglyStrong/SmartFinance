package middleware

import (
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

				switch e := r.(type) {
				case *exceptions.ValidationError:
					controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed", e.Message, e.InvalidParams)
				case *exceptions.NotFoundError:
					controllers.RenderProblem(c, http.StatusNotFound, "not-found", e.Message, nil)
				case *exceptions.ConflictError:
					controllers.RenderProblem(c, http.StatusConflict, "conflict", e.Message, nil)
				case *exceptions.UnauthorizedError:
					controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", e.Message, nil)
				case *exceptions.ForbiddenError:
					controllers.RenderProblem(c, http.StatusForbidden, "forbidden", e.Message, nil)
				case *exceptions.MethodNotAllowedError:
					controllers.RenderProblem(c, http.StatusMethodNotAllowed, "method-not-allowed", e.Message, nil)
				default:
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
				}
				c.Abort()
			}
		}()

		c.Next()
	}
}
