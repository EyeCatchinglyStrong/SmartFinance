package controllers

import (
	"fmt"
	"net/http"

	"github.com/gin-gonic/gin"
	ut "github.com/go-playground/universal-translator"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/translation"
)

const (
	ProblemBaseURI         = "https://smartfinance.ir/problems"
	ContentTypeProblemJSON = "application/problem+json"
)

// ProblemDocument represents an RFC 7807 problem details document with SmartFinance extensions.
type ProblemDocument struct {
	Type          string                    `json:"type"`
	Title         string                    `json:"title"`
	Status        int                       `json:"status"`
	Detail        string                    `json:"detail,omitempty"`
	Instance      string                    `json:"instance"`
	RequestID     string                    `json:"request_id"`
	InvalidParams []exceptions.InvalidParam `json:"invalid_params,omitempty"`
}

// GetRequestID retrieves the request correlation ID from the Gin context.
func GetRequestID(c *gin.Context) string {
	if id, exists := c.Get("request_id"); exists {
		if s, ok := id.(string); ok && s != "" {
			return s
		}
	}
	if id := c.GetHeader("X-Request-Id"); id != "" {
		return id
	}
	return ""
}

// GetTranslator retrieves the universal translator instance from Gin context.
func GetTranslator(c *gin.Context) ut.Translator {
	if t, exists := c.Get("translator"); exists {
		if trans, ok := t.(ut.Translator); ok && trans != nil {
			return trans
		}
	}
	return translation.ResolveTranslator(c.GetHeader("Accept-Language"))
}

// BuildProblem creates a ProblemDocument with localized title and detail.
func BuildProblem(c *gin.Context, status int, slug string, detail string, invalidParams []exceptions.InvalidParam) ProblemDocument {
	trans := GetTranslator(c)

	title := translation.Translate(trans, slug)
	if detail == "" {
		detailKey := slug + "-detail"
		translatedDetail := translation.Translate(trans, detailKey)
		if translatedDetail != detailKey {
			detail = translatedDetail
		}
	}

	instance := c.Request.URL.Path
	if instance == "" {
		instance = "/"
	}

	return ProblemDocument{
		Type:          fmt.Sprintf("%s/%s", ProblemBaseURI, slug),
		Title:         title,
		Status:        status,
		Detail:        detail,
		Instance:      instance,
		RequestID:     GetRequestID(c),
		InvalidParams: invalidParams,
	}
}

// RenderProblem writes an RFC 7807 problem response to the Gin context.
func RenderProblem(c *gin.Context, status int, slug string, detail string, invalidParams []exceptions.InvalidParam) {
	doc := BuildProblem(c, status, slug, detail, invalidParams)
	c.Header("Content-Type", ContentTypeProblemJSON)
	c.JSON(status, doc)
}

// RenderError writes an RFC 7807 problem response corresponding to a known domain error.
func RenderError(c *gin.Context, err error) {
	switch e := err.(type) {
	case *exceptions.ValidationError:
		RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed", e.Message, e.InvalidParams)
	case *exceptions.NotFoundError:
		RenderProblem(c, http.StatusNotFound, "not-found", e.Message, nil)
	case *exceptions.ConflictError:
		RenderProblem(c, http.StatusConflict, "conflict", e.Message, nil)
	case *exceptions.UnauthorizedError:
		RenderProblem(c, http.StatusUnauthorized, "unauthorized", e.Message, nil)
	case *exceptions.ForbiddenError:
		RenderProblem(c, http.StatusForbidden, "forbidden", e.Message, nil)
	case *exceptions.MethodNotAllowedError:
		RenderProblem(c, http.StatusMethodNotAllowed, "method-not-allowed", e.Message, nil)
	default:
		RenderProblem(c, http.StatusInternalServerError, "internal-error", "", nil)
	}
}
