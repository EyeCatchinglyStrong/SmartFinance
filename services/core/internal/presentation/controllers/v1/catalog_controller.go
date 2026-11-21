package v1

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

// TaxonomyReader returns the active taxonomy.
type TaxonomyReader interface {
	Execute(ctx context.Context, ifNoneMatch string) (*catalog.TaxonomyResult, error)
}

// BundleReader returns the latest signed template bundle.
type BundleReader interface {
	Execute(ctx context.Context, since *int, ifNoneMatch string) (*catalog.BundleResult, error)
}

// CatalogController serves the parser-template catalog endpoints (FR-031).
// Guest-token authentication and the 60 requests per device per hour limit
// (FR-033) are added by the router when feature 005 provides them.
type CatalogController struct {
	taxonomy TaxonomyReader
	bundles  BundleReader
}

// NewCatalogController creates a CatalogController.
func NewCatalogController(taxonomy TaxonomyReader, bundles BundleReader) *CatalogController {
	return &CatalogController{taxonomy: taxonomy, bundles: bundles}
}

type templatesQuery struct {
	Since *int `form:"since" validate:"omitempty,gte=0"`
}

// GetTaxonomy handles GET /v1/catalog/taxonomy.
func (c *CatalogController) GetTaxonomy(ctx *gin.Context) {
	res, err := c.taxonomy.Execute(ctx.Request.Context(), ctx.GetHeader("If-None-Match"))
	if err != nil {
		panic(err)
	}
	respondConditional(ctx, res.ETag, res.NotModified, res.Body)
}

// GetTemplates handles GET /v1/catalog/templates.
func (c *CatalogController) GetTemplates(ctx *gin.Context) {
	q := controllers.Receive[templatesQuery](ctx)
	res, err := c.bundles.Execute(ctx.Request.Context(), q.Since, ctx.GetHeader("If-None-Match"))
	if err != nil {
		panic(err)
	}
	respondConditional(ctx, res.ETag, res.NotModified, res.Body)
}

// respondConditional writes 304 with no body, or 200 with the body, and sets
// the ETag whenever there is one.
func respondConditional(ctx *gin.Context, etag string, notModified bool, body any) {
	if etag != "" {
		ctx.Header("ETag", etag)
	}
	if notModified {
		ctx.Status(http.StatusNotModified)
		return
	}
	controllers.RespondOK(ctx, body)
}
