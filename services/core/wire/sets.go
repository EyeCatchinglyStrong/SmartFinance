package wire

import (
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
	"github.com/gin-gonic/gin"
	"github.com/google/wire"
	"gorm.io/gorm"
)

// ApplicationAPI holds the assembled API components.
type ApplicationAPI struct {
	Engine *gin.Engine
	Config *bootstrap.Config
	DB     *gorm.DB
}

// ApplicationWorker holds the assembled worker components (without presentation/Gin).
type ApplicationWorker struct {
	Config *bootstrap.Config
	DB     *gorm.DB
}

// ProvideDatabase initializes the GORM database connection if configured, or returns nil.
func ProvideDatabase(cfg *bootstrap.Config) (*gorm.DB, error) {
	if cfg.CoreDatabaseURL == "" {
		return nil, nil
	}
	return persistence.NewGORMDatabase(cfg.CoreDatabaseURL)
}

// ProvideHealthChecker initializes the health and readiness checker.
func ProvideHealthChecker(db *gorm.DB) *health.Checker {
	var sqlDB health.DBPinger
	if db != nil {
		if s, err := db.DB(); err == nil {
			sqlDB = s
		}
	}
	return health.NewChecker(sqlDB, nil)
}

// ProvideRouter initializes the Gin engine with all routes.
func ProvideRouter(cfg *bootstrap.Config, sysCtrl *controllers.SystemController, exCtrl *v1.ExamplesController) *gin.Engine {
	return routes.SetupRouter(routes.RouterConfig{
		Env:          cfg.AppEnv,
		SystemCtrl:   sysCtrl,
		ExamplesCtrl: exCtrl,
	})
}

var CoreSet = wire.NewSet(
	ProvideDatabase,
	ProvideHealthChecker,
	persistence.NewUnitOfWork,
)

var ExamplesSet = wire.NewSet(
	examples.NewAllocateUseCase,
	v1.NewExamplesController,
)

var PresentationSet = wire.NewSet(
	controllers.NewSystemController,
	ProvideRouter,
)
