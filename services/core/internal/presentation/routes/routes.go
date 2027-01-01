package routes

import (
	"net/http"
	"strings"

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
	Env                  string
	SystemCtrl           *controllers.SystemController
	ExamplesCtrl         *v1.ExamplesController
	CryptoCtrl           *v1.CryptoController
	AccountCtrl          *v1.AccountController
	SpacesCtrl           *v1.SpacesController
	SpaceMemberLookup    middleware.SpaceMemberLookup
	SyncCtrl             *v1.SyncController
	AdminTokenVerifier   middleware.AdminTokenVerifier
	UserTokenVerifier    middleware.UserTokenVerifier
	DevicesCtrl          *v1.DevicesController
	AuthOTPCtrl          *v1.AuthOTPController
	AdminAuthCtrl        *v1.AdminAuthController
	AdminStatsCtrl       *v1.AdminStatsController
	AdminStudioCtrl      *v1.AdminStudioController
	AdminProposalsCtrl   *v1.AdminProposalsController
	CatalogTelemetryCtrl *v1.CatalogTelemetryController
	ClassifyCtrl         *v1.ClassifyController
	FeedbackCtrl         *v1.FeedbackController
	ClassifyJobsCtrl     *v1.ClassifyJobsController
	SearchCtrl           *v1.SearchController
	VoiceCtrl            *v1.VoiceController
	Metrics              *observability.Registry
	CatalogCtrl          *v1.CatalogController
	DictionaryCtrl       *v1.CatalogDictionaryController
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
	r.Use(middleware.SecureCookies(cfg.Env))
	// Voice labelling carries a recording, so it gets a larger bound than the
	// default; every other route keeps the 1 MiB limit.
	r.Use(middleware.MaxBodyBytesWithOverrides(middleware.DefaultMaxBodyBytes, map[string]int64{
		"/v1/voice/label": v1.VoiceMaxBodyBytes,
	}))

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

	// Anonymous device registration & token refresh (005, #856 — public)
	if cfg.DevicesCtrl != nil {
		r.POST("/v1/devices/challenge", cfg.DevicesCtrl.Challenge)
		r.POST("/v1/devices/register", cfg.DevicesCtrl.Register)
		r.POST("/v1/auth/token/refresh", cfg.DevicesCtrl.Refresh)
	}

	var userAuth []gin.HandlerFunc
	if cfg.UserTokenVerifier != nil {
		userAuth = []gin.HandlerFunc{middleware.UserAuthMiddleware(cfg.UserTokenVerifier)}
	}

	// Auth & OTP endpoints (005 — requires guest or user bearer JWT)
	if cfg.AuthOTPCtrl != nil {
		authGrp := r.Group("/v1", userAuth...)
		authGrp.GET("/auth/captcha", cfg.AuthOTPCtrl.Captcha)
		authGrp.POST("/auth/logout", cfg.AuthOTPCtrl.Logout)
		authGrp.POST("/auth/otp/send", cfg.AuthOTPCtrl.Send)
		authGrp.POST("/auth/otp/verify", cfg.AuthOTPCtrl.Verify)
		authGrp.GET("/me", cfg.AuthOTPCtrl.Me)
	}

	// Crypto portfolio proxy endpoints
	if cfg.CryptoCtrl != nil {
		g := r.Group("/v1/crypto", userAuth...)
		g.POST("/balances", cfg.CryptoCtrl.GetBalances)
		g.GET("/prices", cfg.CryptoCtrl.GetPrices)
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

	// Classification endpoints (007)
	if cfg.ClassifyCtrl != nil || cfg.ClassifyJobsCtrl != nil || cfg.FeedbackCtrl != nil || cfg.SearchCtrl != nil || cfg.VoiceCtrl != nil {
		g := r.Group("/v1", userAuth...)
		if cfg.ClassifyCtrl != nil {
			g.POST("/classify", cfg.ClassifyCtrl.Classify)
		}
		if cfg.ClassifyJobsCtrl != nil {
			g.POST("/classify/jobs", cfg.ClassifyJobsCtrl.Create)
			g.GET("/classify/jobs/:job_id", cfg.ClassifyJobsCtrl.Get)
		}
		if cfg.FeedbackCtrl != nil {
			g.POST("/feedback", cfg.FeedbackCtrl.Submit)
		}
		if cfg.SearchCtrl != nil {
			g.POST("/search/interpret", cfg.SearchCtrl.Interpret)
		}
		if cfg.VoiceCtrl != nil {
			g.POST("/voice/label", cfg.VoiceCtrl.Label)
		}
	}

	// Taxonomy, signed template bundle (006), and catalog telemetry (018)
	if cfg.CatalogCtrl != nil || cfg.DictionaryCtrl != nil || cfg.CatalogTelemetryCtrl != nil {
		g := r.Group("/v1/catalog", userAuth...)
		if cfg.CatalogCtrl != nil {
			g.GET("/taxonomy", cfg.CatalogCtrl.Taxonomy)
			g.GET("/templates", cfg.CatalogCtrl.Templates)
		}
		if cfg.DictionaryCtrl != nil {
			g.GET("/merchant-dictionary", cfg.DictionaryCtrl.Get)
		}
		if cfg.CatalogTelemetryCtrl != nil {
			g.POST("/skeletons", cfg.CatalogTelemetryCtrl.SubmitSkeletons)
			g.POST("/parse-stats", cfg.CatalogTelemetryCtrl.SubmitParseStats)
		}
	}

	// Admin Portal endpoints (018)
	if cfg.AdminAuthCtrl != nil {
		r.POST("/admin/v1/auth/login", cfg.AdminAuthCtrl.Login)
		r.POST("/admin/v1/auth/refresh", cfg.AdminAuthCtrl.Refresh)
		r.POST("/admin/v1/auth/logout", cfg.AdminAuthCtrl.Logout)
	}
	if cfg.AdminAuthCtrl != nil || cfg.AdminStatsCtrl != nil || cfg.AdminStudioCtrl != nil || cfg.AdminProposalsCtrl != nil {
		adm := r.Group("/admin/v1", middleware.AdminAuthMiddleware(cfg.AdminTokenVerifier))
		if cfg.AdminStatsCtrl != nil {
			adm.GET("/stats", cfg.AdminStatsCtrl.GetStats)
		}
		if cfg.AdminAuthCtrl != nil {
			adm.POST("/auth/password", cfg.AdminAuthCtrl.ChangePassword)
		}
		if cfg.AdminStudioCtrl != nil {
			adm.GET("/templates", cfg.AdminStudioCtrl.ListTemplates)
			adm.GET("/bundles", cfg.AdminStudioCtrl.ListBundles)
			adm.POST("/bundles:publish", middleware.RequireAdminPermission("catalog_publisher"), cfg.AdminStudioCtrl.PublishBundle)
			adm.GET("/template-drafts", cfg.AdminStudioCtrl.ListDrafts)
			adm.POST("/template-drafts", cfg.AdminStudioCtrl.CreateDraft)
			adm.GET("/template-drafts/:draft_id", cfg.AdminStudioCtrl.GetDraft)
			adm.PUT("/template-drafts/:draft_id", cfg.AdminStudioCtrl.UpdateDraft)
			adm.DELETE("/template-drafts/:draft_id", cfg.AdminStudioCtrl.DeleteDraft)
			adm.POST("/template-drafts/:draft_id", func(c *gin.Context) {
				if strings.HasSuffix(c.Param("draft_id"), ":test") {
					cfg.AdminStudioCtrl.TestDraft(c)
					return
				}
				controllers.RenderProblem(c, http.StatusNotFound, "not-found", "route not found", nil)
			})
		}
		if cfg.AdminProposalsCtrl != nil {
			adm.GET("/proposals", cfg.AdminProposalsCtrl.ListProposals)
			adm.GET("/proposals/:proposal_id/samples", cfg.AdminProposalsCtrl.GetSamples)
			adm.POST("/proposals/:proposal_id", func(c *gin.Context) {
				if strings.HasSuffix(c.Param("proposal_id"), ":reject") {
					cfg.AdminProposalsCtrl.RejectProposal(c)
					return
				}
				controllers.RenderProblem(c, http.StatusNotFound, "not-found", "route not found", nil)
			})
			adm.GET("/quality", cfg.AdminProposalsCtrl.GetQuality)
		}
	}

	// Non-production endpoints
	if docs.IsDocsAllowed(cfg.Env) {
		docs.RegisterDocs(r, cfg.Env)

		if cfg.ExamplesCtrl != nil {
			r.POST("/v1/_examples/money:allocate", cfg.ExamplesCtrl.AllocateMoney)
			r.GET("/v1/_examples/error", cfg.ExamplesCtrl.TestError)
		}
	}

	return r
}
