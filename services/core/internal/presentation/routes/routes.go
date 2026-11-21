package routes

import (
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/docs"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

// RouterConfig contains dependencies and configuration needed to assemble the HTTP router.
type RouterConfig struct {
	Env          string
	SystemCtrl   *controllers.SystemController
	ExamplesCtrl *v1.ExamplesController
	CryptoCtrl   *v1.CryptoController
	// CatalogCtrl is nil until feature 005 supplies guest-token auth and the
	// per-device rate limit these routes require (FR-033).
	CatalogCtrl *v1.CatalogController
}

// SetupRouter configures the Gin engine with all middleware and routes according to specifications.
func SetupRouter(cfg RouterConfig) *gin.Engine {
	gin.SetMode(gin.ReleaseMode)
	r := gin.New()
	r.HandleMethodNotAllowed = true
	_ = r.SetTrustedProxies(nil)

	// Register middleware in mandatory order: Request ID -> Localization -> Access Log -> Recovery -> MaxBodyBytes
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.AccessLog())
	r.Use(middleware.Recovery())
	r.Use(middleware.MaxBodyBytes(middleware.DefaultMaxBodyBytes))

	// NoRoute and NoMethod RFC 7807 problem handlers
	r.NoRoute(func(c *gin.Context) {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "", nil)
	})

	r.NoMethod(func(c *gin.Context) {
		controllers.RenderProblem(c, http.StatusMethodNotAllowed, "method-not-allowed", "", nil)
	})

	// System health & readiness endpoints
	if cfg.SystemCtrl != nil {
		r.GET("/healthz", cfg.SystemCtrl.Live)
		r.GET("/live", cfg.SystemCtrl.Live)
		r.GET("/readyz", cfg.SystemCtrl.Ready)
		r.GET("/ready", cfg.SystemCtrl.Ready)
		r.GET("/health", cfg.SystemCtrl.Ready)
	}

	// Crypto portfolio proxy endpoints
	if cfg.CryptoCtrl != nil {
		r.POST("/v1/crypto/balances", cfg.CryptoCtrl.GetBalances)
		r.GET("/v1/crypto/prices", cfg.CryptoCtrl.GetPrices)
	}

	// Parser template catalog
	if cfg.CatalogCtrl != nil {
		r.GET("/v1/catalog/taxonomy", cfg.CatalogCtrl.GetTaxonomy)
		r.GET("/v1/catalog/templates", cfg.CatalogCtrl.GetTemplates)
	}

	// Non-production endpoints
	if docs.IsDocsAllowed(cfg.Env) {
		docs.RegisterDocs(r, cfg.Env)

		if cfg.ExamplesCtrl != nil {
			r.POST("/v1/_examples/money:allocate", cfg.ExamplesCtrl.AllocateMoney)
		}
	}

	return r
}
