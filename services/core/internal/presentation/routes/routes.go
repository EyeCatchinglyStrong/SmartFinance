package routes

import (
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/docs"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

// RouterConfig contains dependencies and configuration needed to assemble the HTTP router.
type RouterConfig struct {
	Env               string
	SystemCtrl        *controllers.SystemController
	ExamplesCtrl      *v1.ExamplesController
	CryptoCtrl        *v1.CryptoController
	AccountCtrl       *v1.AccountController
	SpacesCtrl        *v1.SpacesController
	SpaceMemberLookup middleware.SpaceMemberLookup
	SyncCtrl          *v1.SyncController
	Metrics           *observability.Registry
}

// SetupRouter configures the Gin engine with all middleware and routes according to specifications.
func SetupRouter(cfg RouterConfig) *gin.Engine {
	gin.SetMode(gin.ReleaseMode)
	r := gin.New()
	r.HandleMethodNotAllowed = true
	_ = r.SetTrustedProxies(nil)

	// Register middleware in mandatory order: Request ID -> Metrics -> Localization -> Access Log -> Recovery -> MaxBodyBytes
	r.Use(middleware.RequestID())
	if cfg.Metrics != nil {
		r.Use(middleware.Metrics(cfg.Metrics))
	}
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

	// Account & device deletion endpoints (017)
	if cfg.AccountCtrl != nil {
		r.DELETE("/v1/me", cfg.AccountCtrl.DeleteMe)
		r.DELETE("/v1/devices/me", cfg.AccountCtrl.DeleteMyDevice)
	}

	// Shared Spaces endpoints (013)
	if cfg.SpacesCtrl != nil {
		r.POST("/v1/spaces", cfg.SpacesCtrl.CreateSpace)
		r.GET("/v1/spaces", cfg.SpacesCtrl.ListSpaces)
		r.POST("/v1/spaces/join", cfg.SpacesCtrl.JoinSpace)

		sp := r.Group("/v1/spaces/:space_id", middleware.SpaceMembershipMiddleware(cfg.SpaceMemberLookup))
		sp.GET("", cfg.SpacesCtrl.GetSpace)
		sp.PATCH("", middleware.RequireSpaceRole(entities.SpaceRoleOwner), cfg.SpacesCtrl.UpdateSpace)
		sp.DELETE("", middleware.RequireSpaceRole(entities.SpaceRoleOwner), cfg.SpacesCtrl.DeleteSpace)
		sp.POST("/invite-code:rotate", middleware.RequireSpaceRole(entities.SpaceRoleOwner), cfg.SpacesCtrl.RotateInviteCode)
		sp.POST("/members", middleware.RequireSpaceRole(entities.SpaceRoleOwner), cfg.SpacesCtrl.AddPlaceholderMember)
		sp.DELETE("/members/:member_id", cfg.SpacesCtrl.RemoveMember)
		sp.GET("/expenses", cfg.SpacesCtrl.ListExpenses)
		sp.POST("/expenses", cfg.SpacesCtrl.AddExpense)
		sp.DELETE("/expenses/:expense_id", cfg.SpacesCtrl.DeleteExpense)
		sp.GET("/settlement-plan", cfg.SpacesCtrl.GetSettlementPlan)
		sp.POST("/settlements", cfg.SpacesCtrl.CreateSettlement)
		sp.POST("/settlements/:settlement_id", cfg.SpacesCtrl.ConfirmSettlement)
	}

	// Cloud Sync endpoints (016)
	if cfg.SyncCtrl != nil {
		r.POST("/v1/sync/push", cfg.SyncCtrl.Push)
		r.GET("/v1/sync/pull", cfg.SyncCtrl.Pull)
		r.GET("/v1/sync/status", cfg.SyncCtrl.Status)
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
