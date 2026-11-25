package v1

import (
	"context"
	"errors"
	"math"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

// TaxonomyReader is the use case behind GET /v1/catalog/taxonomy.
type TaxonomyReader interface {
	Run(ctx context.Context, ifNoneMatch string) (*catalog.Payload, error)
}

// BundleReader is the use case behind GET /v1/catalog/templates.
type BundleReader interface {
	Run(ctx context.Context, since int, ifNoneMatch string) (*catalog.Payload, error)
}

// DeviceLimiter decides whether a device may make another request.
type DeviceLimiter interface {
	Allow(deviceID string) (bool, time.Duration)
}

// CatalogController serves the taxonomy and the signed template bundle
// (feature 006 FR-033). Both need a device token, which stops anonymous
// scraping and gives the 60 requests per device per hour limit something to
// count.
type CatalogController struct {
	taxonomy TaxonomyReader
	bundles  BundleReader
	limiter  DeviceLimiter
}

// NewCatalogController creates a CatalogController.
func NewCatalogController(taxonomy TaxonomyReader, bundles BundleReader, limiter DeviceLimiter) *CatalogController {
	return &CatalogController{taxonomy: taxonomy, bundles: bundles, limiter: limiter}
}

// Taxonomy handles GET /v1/catalog/taxonomy.
func (ctrl *CatalogController) Taxonomy(c *gin.Context) {
	if !ctrl.admit(c) {
		return
	}
	p, err := ctrl.taxonomy.Run(c.Request.Context(), c.GetHeader("If-None-Match"))
	ctrl.respond(c, p, err)
}

// Templates handles GET /v1/catalog/templates?since=N.
func (ctrl *CatalogController) Templates(c *gin.Context) {
	if !ctrl.admit(c) {
		return
	}
	since := 0
	if raw := c.Query("since"); raw != "" {
		v, err := strconv.Atoi(raw)
		if err != nil || v < 0 {
			controllers.RenderError(c, exceptions.NewValidationError("invalid catalog request",
				exceptions.InvalidParam{Name: "since", Reason: "must be an integer, 0 or more"}))
			return
		}
		since = v
	}
	p, err := ctrl.bundles.Run(c.Request.Context(), since, c.GetHeader("If-None-Match"))
	ctrl.respond(c, p, err)
}

// admit checks the device token and the rate limit. It writes the problem and
// returns false when the request must stop.
func (ctrl *CatalogController) admit(c *gin.Context) bool {
	deviceID := strings.TrimSpace(c.GetString("device_id"))
	if deviceID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "device token required", nil)
		return false
	}
	if ctrl.limiter != nil {
		if ok, retry := ctrl.limiter.Allow(deviceID); !ok {
			c.Header("Retry-After", strconv.Itoa(int(math.Ceil(retry.Seconds()))))
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "", nil)
			return false
		}
	}
	return true
}

func (ctrl *CatalogController) respond(c *gin.Context, p *catalog.Payload, err error) {
	if err != nil {
		if errors.Is(err, catalog.ErrNoCatalog) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "", nil)
			return
		}
		panic(err) // Recovery renders it as a 500 problem
	}
	if p.ETag != "" {
		c.Header("ETag", p.ETag)
	}
	if p.NotModified {
		c.Status(http.StatusNotModified)
		return
	}
	c.Data(http.StatusOK, "application/json; charset=utf-8", p.Body)
}
