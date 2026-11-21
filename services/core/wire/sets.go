package wire

import (
	"context"

	"github.com/gin-gonic/gin"
	"github.com/google/wire"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	cryptoPorts "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

// ApplicationAPI holds the assembled API components.
type ApplicationAPI struct {
	Engine   *gin.Engine
	Config   *bootstrap.Config
	DB       *gorm.DB
	AIClient *aigrpc.Client
	Metrics  *observability.Registry
}

// ApplicationWorker holds the assembled worker components (without presentation/Gin).
type ApplicationWorker struct {
	Config  *bootstrap.Config
	DB      *gorm.DB
	Metrics *observability.Registry
}

// ProvideDatabase initializes the GORM database connection if configured, or returns nil.
func ProvideDatabase(cfg *bootstrap.Config) (*gorm.DB, error) {
	if cfg.CoreDatabaseURL == "" {
		return nil, nil
	}
	return persistence.NewGORMDatabase(cfg.CoreDatabaseURL)
}

// ProvideAIClient initializes the lazy AI gRPC client if AIGRPCAddr is configured.
func ProvideAIClient(cfg *bootstrap.Config) (*aigrpc.Client, error) {
	if cfg.AIGRPCAddr == "" {
		return nil, nil
	}
	return aigrpc.Dial(aigrpc.Config{Target: cfg.AIGRPCAddr})
}

type aiHealthAdapter struct {
	client *aigrpc.Client
}

func (a aiHealthAdapter) Ping(ctx context.Context) error {
	return a.client.Health(ctx)
}

// ProvideHealthChecker initializes the health and readiness checker.
func ProvideHealthChecker(db *gorm.DB, aiClient *aigrpc.Client) *health.Checker {
	var sqlDB health.DBPinger
	if db != nil {
		if s, err := db.DB(); err == nil {
			sqlDB = s
		}
	}
	var aiPinger health.AIPinger
	if aiClient != nil {
		aiPinger = aiHealthAdapter{client: aiClient}
	}
	return health.NewChecker(sqlDB, aiPinger)
}

// ProvideCryptoController initializes the crypto controller with adapters, cache, and rate limiters.
func ProvideCryptoController(cfg *bootstrap.Config) (*v1.CryptoController, error) {
	cache := infraCrypto.NewMemoryCryptoCache()
	tokens, err := infraCrypto.LoadDefaultCryptoTokensConfig()
	if err != nil {
		return nil, err
	}

	evm := infraCrypto.NewEtherscanProvider("", cfg.EtherscanAPIKey, tokens, nil)
	btc := infraCrypto.NewEsploraProvider("", nil)
	tron := infraCrypto.NewTronGridProvider("", cfg.TronGridAPIKey, tokens, nil)
	cg := infraCrypto.NewCoinGeckoProvider("", cfg.CoinGeckoAPIKey, nil)
	nob := infraCrypto.NewNobitexProvider(cfg.NobitexBaseURL, nil)

	var (
		evmProv  cryptoPorts.BalanceProvider = evm
		btcProv  cryptoPorts.BalanceProvider = btc
		tronProv cryptoPorts.BalanceProvider = tron
		cgProv   cryptoPorts.PriceProvider   = cg
		nobProv  cryptoPorts.IRRRateProvider = nob
	)
	if cfg.DemoCryptoFallback {
		fake := infraCrypto.NewFakeCryptoProvider()
		evmProv = infraCrypto.NewFallbackBalanceProvider(evm, fake)
		btcProv = infraCrypto.NewFallbackBalanceProvider(btc, fake)
		tronProv = infraCrypto.NewFallbackBalanceProvider(tron, fake)
		cgProv = infraCrypto.NewFallbackPriceProvider(cg, fake)
		nobProv = infraCrypto.NewFallbackIRRRateProvider(nob, fake)
	}

	limiter := infraCrypto.NewProviderRateLimiter()
	valAdapter := address.NewValidatorAdapter()
	balUC := cryptoUseCase.NewBalancesUseCase(evmProv, btcProv, tronProv, valAdapter, cache, limiter)
	priceUC := cryptoUseCase.NewPricesUseCase(cgProv, nobProv, cache, limiter)
	devLimiter := infraCrypto.NewDeviceRateLimiter()

	return v1.NewCryptoController(balUC, priceUC, devLimiter), nil
}

// ProvideMetrics initializes the Prometheus metrics registry and hooks DB pool stats if available.
func ProvideMetrics(db *gorm.DB) *observability.Registry {
	reg := observability.NewRegistry()
	if db != nil {
		if sqlDB, err := db.DB(); err == nil {
			reg.SetDBStatsProvider(sqlDB.Stats)
		}
	}
	return reg
}

// ProvideRouter initializes the Gin engine with all routes.
func ProvideRouter(cfg *bootstrap.Config, sysCtrl *controllers.SystemController, exCtrl *v1.ExamplesController, cryptoCtrl *v1.CryptoController, metrics *observability.Registry) *gin.Engine {
	return routes.SetupRouter(routes.RouterConfig{
		Env:          cfg.AppEnv,
		SystemCtrl:   sysCtrl,
		ExamplesCtrl: exCtrl,
		CryptoCtrl:   cryptoCtrl,
		Metrics:      metrics,
	})
}

var CoreSet = wire.NewSet(
	ProvideDatabase,
	ProvideMetrics,
	ProvideAIClient,
	ProvideHealthChecker,
	persistence.NewUnitOfWork,
)

var ExamplesSet = wire.NewSet(
	examples.NewAllocateUseCase,
	v1.NewExamplesController,
)

var PresentationSet = wire.NewSet(
	controllers.NewSystemController,
	ProvideCryptoController,
	ProvideRouter,
)
