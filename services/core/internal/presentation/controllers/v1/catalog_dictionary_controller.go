package v1

import (
	"context"
	"errors"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

// DictionaryReader is the use case behind GET /v1/catalog/merchant-dictionary.
type DictionaryReader interface {
	Get(ctx context.Context, since int64, pageToken, ifNoneMatch string) (*classify.DictionaryResult, error)
}

// CatalogDictionaryController serves the merchant dictionary delta (007 FR-024).
type CatalogDictionaryController struct {
	uc DictionaryReader
}

// NewCatalogDictionaryController creates a CatalogDictionaryController.
func NewCatalogDictionaryController(uc DictionaryReader) *CatalogDictionaryController {
	return &CatalogDictionaryController{uc: uc}
}

// Get handles GET /v1/catalog/merchant-dictionary?since=&page_token=.
func (ctrl *CatalogDictionaryController) Get(c *gin.Context) {
	if strings.TrimSpace(c.GetString("device_id")) == "" && strings.TrimSpace(c.GetString("user_id")) == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authentication required", nil)
		return
	}
	var since int64
	if raw := c.Query("since"); raw != "" {
		v, err := strconv.ParseInt(raw, 10, 64)
		if err != nil || v < 0 {
			controllers.RenderError(c, exceptions.NewValidationError("invalid dictionary request",
				exceptions.InvalidParam{Name: "since", Reason: "must be an integer, 0 or more"}))
			return
		}
		since = v
	}

	res, err := ctrl.uc.Get(c.Request.Context(), since, c.Query("page_token"), c.GetHeader("If-None-Match"))
	if err != nil {
		if errors.Is(err, classify.ErrDictionaryUnavailable) {
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "", nil)
			return
		}
		controllers.RenderError(c, err)
		return
	}
	c.Header("ETag", res.ETag)
	if res.NotModified {
		c.Status(http.StatusNotModified)
		return
	}
	c.Data(http.StatusOK, "application/json; charset=utf-8", res.Body)
}
