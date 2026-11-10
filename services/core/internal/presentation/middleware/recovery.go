package middleware

import (
	"log/slog"
	"net/http"
	"runtime/debug"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
)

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
					controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "", nil)
				}
				c.Abort()
			}
		}()

		c.Next()
	}
}
