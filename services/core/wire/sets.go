package wire

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"log/slog"
	"math"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/wire"
	"golang.org/x/time/rate"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	cryptoPorts "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraAdmin "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/admin"
	infraCache "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache"
	infraClassify "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
	infraEnvelope "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	otpFake "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/otp/fake"
	otpFerz "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/otp/ferz"
	otpRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/otp/redisstore"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	infraRepo "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/ratelimit"
	infraRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/redis"
	infraJWT "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	refreshRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/refresh_redis"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	adminUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
	authUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/auth"
	catalogUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
	classifyUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
	devicesUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
	searchUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
	voiceUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/voice"
)

// ApplicationAPI holds the assembled API components.
type ApplicationAPI struct {
	Engine   *gin.Engine
	Config   *bootstrap.Config
	DB       *gorm.DB
	Redis    *infraRedis.Client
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

// ProvideRedisClient initializes the single shared Redis client pool if REDIS_URL is configured.
func ProvideRedisClient(cfg *bootstrap.Config) (*infraRedis.Client, error) {
	if cfg == nil || cfg.RedisURL == "" {
		return nil, nil
	}
	client, err := infraRedis.NewClient(cfg.RedisURL)
	if err != nil {
		return nil, fmt.Errorf("wire shared redis client: %w", err)
	}
	return client, nil
}

// ProvideRefreshStore initializes the shared Redis-backed refresh-token store when Redis is configured.
func ProvideRefreshStore(cfg *bootstrap.Config, redisClient *infraRedis.Client) (*refreshRedis.Store, error) {
	if redisClient == nil {
		return nil, nil
	}
	var graceKey []byte
	if cfg != nil {
		if cfg.KEK != "" {
			graceKey = []byte(cfg.KEK)
		} else if cfg.OTPHMACKey != "" {
			graceKey = []byte(cfg.OTPHMACKey)
		}
	}
	store, err := refreshRedis.NewStore(redisClient.Raw(), graceKey)
	if err != nil {
		return nil, fmt.Errorf("wire refresh store: %w", err)
	}
	return store, nil
}

// ProvideHealthChecker initializes the health and readiness checker.
func ProvideHealthChecker(db *gorm.DB, aiClient *aigrpc.Client, redisClient *infraRedis.Client) *health.Checker {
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
	var redisPinger health.RedisPinger
	if redisClient != nil {
		redisPinger = redisClient
	}
	return health.NewChecker(sqlDB, aiPinger, redisPinger)
}

// ProvideCryptoController initializes the crypto controller with adapters, cache, and rate limiters.
func ProvideCryptoController(cfg *bootstrap.Config, redisClient *infraRedis.Client) (*v1.CryptoController, error) {
	var cache cryptoPorts.CryptoCache = infraCrypto.NewMemoryCryptoCache()
	var devLimiter v1.CryptoDeviceLimiter = infraCrypto.NewDeviceRateLimiter()
	if redisClient != nil {
		cache = infraCrypto.NewRedisCryptoCache(redisClient.Raw())
		devLimiter = infraCrypto.NewRedisDeviceRateLimiter(redisClient.Raw())
	}
	tokens, err := infraCrypto.LoadDefaultCryptoTokensConfig()
	if err != nil {
		return nil, err
	}

	var (
		evmProv  cryptoPorts.BalanceProvider
		btcProv  cryptoPorts.BalanceProvider
		tronProv cryptoPorts.BalanceProvider
		cgProv   cryptoPorts.PriceProvider
		nobProv  cryptoPorts.IRRRateProvider
	)
	if cfg.CryptoProviders == "fake" {
		fake := infraCrypto.NewFakeCryptoProvider()
		evmProv = fake
		btcProv = fake
		tronProv = fake
		cgProv = fake
		nobProv = fake
	} else {
		evm := infraCrypto.NewEtherscanProvider(cfg.EtherscanBaseURL, cfg.EtherscanAPIKey, tokens, nil)
		btc := infraCrypto.NewEsploraProvider(cfg.EsploraBaseURL, nil)
		tron := infraCrypto.NewTronGridProvider(cfg.TronGridBaseURL, cfg.TronGridAPIKey, tokens, nil)
		cg := infraCrypto.NewCoinGeckoProvider(cfg.CoinGeckoBaseURL, cfg.CoinGeckoAPIKey, nil)
		nob := infraCrypto.NewNobitexProvider(cfg.NobitexBaseURL, nil)

		evmProv = evm
		btcProv = btc
		tronProv = tron
		cgProv = cg
		nobProv = nob
		if cfg.DemoCryptoFallback {
			fake := infraCrypto.NewFakeCryptoProvider()
			evmProv = infraCrypto.NewFallbackBalanceProvider(evm, fake)
			btcProv = infraCrypto.NewFallbackBalanceProvider(btc, fake)
			tronProv = infraCrypto.NewFallbackBalanceProvider(tron, fake)
			cgProv = infraCrypto.NewFallbackPriceProvider(cg, fake)
			nobProv = infraCrypto.NewFallbackIRRRateProvider(nob, fake)
		}
	}

	limiter := infraCrypto.NewProviderRateLimiter()
	applyRate := func(name string, rps float64) { //nolint:forbidigo // requests-per-second rate limit, not money (INV-7)
		if rps > 0 {
			limiter.SetLimiter(name, rate.Limit(rps), max(1, int(math.Ceil(rps))))
		}
	}
	applyRate("etherscan", cfg.CryptoRateEtherscanRPS)
	applyRate("trongrid", cfg.CryptoRateTronGridRPS)
	applyRate("mempool", cfg.CryptoRateMempoolRPS)
	applyRate("coingecko", cfg.CryptoRateCoinGeckoRPS)
	applyRate("nobitex", cfg.CryptoRateNobitexRPS)
	valAdapter := address.NewValidatorAdapter()
	balUC := cryptoUseCase.NewBalancesUseCase(evmProv, btcProv, tronProv, valAdapter, cache, limiter)
	priceUC := cryptoUseCase.NewPricesUseCase(cgProv, nobProv, cache, limiter)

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

// ProvideAIAdapter builds the circuit-broken AIClient adapter when an AI gRPC connection exists.
func ProvideAIAdapter(cfg *bootstrap.Config, aiClient *aigrpc.Client, metrics *observability.Registry) *aigrpc.AIClient {
	if aiClient == nil {
		return nil
	}
	opts := aigrpc.AIClientOptions{}
	if cfg != nil {
		opts.ClassifyTimeout = cfg.ClassifyTimeout
	}
	if metrics != nil {
		opts.OnStateChange = func(_ string, _, to aigrpc.State) {
			metrics.SetAICircuitState(int(to))
		}
	}
	return aigrpc.NewAIClient(aiClient, opts)
}

// ProvideClassifyController builds POST /v1/classify with quota, idempotency, scrubbing, and AI breaker.
func ProvideClassifyController(ai *aigrpc.AIClient, uow ports.UnitOfWork, metrics *observability.Registry, redisClient *infraRedis.Client) *v1.ClassifyController {
	var classifier ports.AIClassifier
	if ai != nil {
		classifier = ai
	}
	uc := classifyUseCase.New(
		classifier,
		infraClassify.NewPIIScrubber(),
		infraClassify.NewMemoryQuotaStore(),
		provideIdempotencyStore(redisClient),
		infraClassify.NewTaxonomyAdapter(uow),
		slog.Default(),
	).WithMetrics(metrics)
	return v1.NewClassifyController(uc)
}

// ProvideClassifyJobsController builds POST and GET /v1/classify/jobs. Jobs are
// shared with core-worker through Redis, so without REDIS_URL the routes are not
// mounted.
func ProvideClassifyJobsController(redisClient *infraRedis.Client, uow ports.UnitOfWork) *v1.ClassifyJobsController {
	if redisClient == nil {
		return nil
	}
	return v1.NewClassifyJobsController(classifyUseCase.NewJobs(
		uow,
		infraClassify.NewRedisJobStore(redisClient.Raw()),
		infraClassify.NewPIIScrubber(),
		provideIdempotencyStore(redisClient),
		infraClassify.NewTaxonomyAdapter(uow),
		slog.Default(),
	))
}

// provideIdempotencyStore shares idempotency records and locks through Redis
// when it is configured; a single process can keep them in memory.
func provideIdempotencyStore(redisClient *infraRedis.Client) ports.IdempotencyStore {
	if redisClient == nil {
		return infraClassify.NewMemoryIdempotencyStore()
	}
	return infraClassify.NewRedisIdempotencyStore(redisClient.Raw())
}

// ProvideFeedbackController builds POST /v1/feedback writing feedback.submitted to core.outbox_events.
func ProvideFeedbackController(cfg *bootstrap.Config, uow ports.UnitOfWork, redisClient *infraRedis.Client) *v1.FeedbackController {
	tax := infraClassify.NewTaxonomyAdapter(uow)
	uc := classifyUseCase.NewFeedback(
		uow,
		infraClassify.NewHMACContributorHasher(cfg.FeedbackHMACKey),
		infraClassify.NewPIIScrubber(),
		infraClassify.NewMemoryQuotaStore(),
		provideIdempotencyStore(redisClient),
		tax,
		tax,
		slog.Default(),
	)
	return v1.NewFeedbackController(uc)
}

// ProvideCatalogController builds GET /v1/catalog/taxonomy and GET /v1/catalog/templates.
func ProvideCatalogController(uow ports.UnitOfWork) *v1.CatalogController {
	cache := infraCache.NewCatalogCache(infraCache.NewInMemoryKVStore(), 5*time.Minute)
	taxUC := catalogUseCase.NewGetTaxonomyUseCase(uow, cache)
	bundleUC := catalogUseCase.NewGetBundleUseCase(uow, cache)
	return v1.NewCatalogController(taxUC, bundleUC, ratelimit.NewDeviceLimiter(60, time.Hour))
}

type aiSkeletonForwarderAdapter struct {
	ai *aigrpc.AIClient
}

func (a aiSkeletonForwarderAdapter) SubmitSkeletons(ctx context.Context, contributorHMAC []byte, items []catalogUseCase.SkeletonItem) error {
	pbItems := make([]*aiv1.Skeleton, 0, len(items))
	for _, it := range items {
		senderID := it.SenderID
		if senderID == "" {
			senderID = it.BankID
		}
		sum := sha256.Sum256([]byte(it.SkeletonText))
		pbItems = append(pbItems, &aiv1.Skeleton{
			BankId:          it.BankID,
			SenderId:        senderID,
			SkeletonText:    it.SkeletonText,
			ContributorHmac: contributorHMAC,
			BundleVersion:   int32(it.BundleVersion),
			SkeletonHash:    hex.EncodeToString(sum[:]),
		})
	}
	_, err := a.ai.SubmitSkeletons(ctx, pbItems)
	return err
}

// ProvideCatalogTelemetryController builds POST /v1/catalog/skeletons and POST /v1/catalog/parse-stats (018, N-10).
func ProvideCatalogTelemetryController(cfg *bootstrap.Config, db *gorm.DB, ai *aigrpc.AIClient, redisClient *infraRedis.Client) *v1.CatalogTelemetryController {
	var fwd catalogUseCase.AISkeletonForwarder
	if ai != nil {
		fwd = aiSkeletonForwarderAdapter{ai: ai}
	}
	hmacKey := []byte(cfg.FeedbackHMACKey)
	if len(hmacKey) == 0 && cfg.AppEnv != bootstrap.EnvProduction {
		hmacKey = []byte("dev-skeleton-hmac-key-at-least-32b")
	}
	svc := catalogUseCase.NewTelemetryService(infraRepo.NewAdminRepository(db), fwd, hmacKey, nil)
	if redisClient != nil {
		svc.WithQuotaStore(ratelimit.NewRedisSkeletonQuotaStore(redisClient.Raw()))
	}
	return v1.NewCatalogTelemetryController(svc)
}

// ProvideDictionaryController builds GET /v1/catalog/merchant-dictionary.
func ProvideDictionaryController(ai *aigrpc.AIClient, uow ports.UnitOfWork, redisClient *infraRedis.Client) *v1.CatalogDictionaryController {
	// core-worker invalidates this cache, so it must be shared when Redis exists.
	var store infraCache.KVStore = infraCache.NewInMemoryKVStore()
	if redisClient != nil {
		store = infraCache.NewRedisKVStore(redisClient.Raw())
	}
	var knowledge ports.AIKnowledge
	if ai != nil {
		knowledge = ai
	}
	uc := classifyUseCase.NewDictionary(
		knowledge,
		store,
		infraClassify.NewTaxonomyAdapter(uow),
		slog.Default(),
	)
	return v1.NewCatalogDictionaryController(uc)
}

// ProvideSearchController builds POST /v1/search/interpret.
func ProvideSearchController(ai *aigrpc.AIClient, uow ports.UnitOfWork) *v1.SearchController {
	var ledgerSearch ports.AILedgerSearch
	if ai != nil {
		ledgerSearch = ai
	}
	uc := searchUseCase.NewInterpretUseCase(
		ledgerSearch,
		infraClassify.NewPIIScrubber(),
		infraClassify.NewTaxonomyAdapter(uow),
		slog.Default(),
	)
	return v1.NewSearchController(uc, ratelimit.NewDeviceLimiter(20, time.Hour))
}

// ProvideVoiceController builds POST /v1/voice/label (022). The AI client is the
// only path to speech recognition and row selection; without it the endpoint
// answers 503 and the app falls back to its own on-device matcher.
func ProvideVoiceController(ai *aigrpc.AIClient, uow ports.UnitOfWork) *v1.VoiceController {
	var voiceAI ports.AIVoiceLabel
	if ai != nil {
		voiceAI = ai
	}
	uc := voiceUseCase.NewLabelUseCase(
		voiceAI,
		infraClassify.NewPIIScrubber(),
		infraClassify.NewTaxonomyAdapter(uow),
		slog.Default(),
	)
	return v1.NewVoiceController(uc, ratelimit.NewDeviceLimiter(60, time.Hour))
}

type jwtIssuerAdapter struct {
	issuer *infraJWT.Issuer
}

func (a jwtIssuerAdapter) IssueGuest(deviceID string) (string, int, error) {
	return a.issuer.IssueGuest(deviceID)
}

func (a jwtIssuerAdapter) IssueUser(deviceID, userID string) (string, int, error) {
	return a.issuer.IssueUser(deviceID, userID)
}

func (a jwtIssuerAdapter) NewRefreshToken() (string, error) {
	return infraJWT.NewOpaqueRefreshToken()
}

func (a jwtIssuerAdapter) VerifyUserToken(token string) (*middleware.UserVerifiedClaims, error) {
	c, err := a.issuer.Verify(token)
	if err != nil {
		return nil, err
	}
	return &middleware.UserVerifiedClaims{
		DeviceID: c.DeviceID,
		UserID:   c.UserID,
		Role:     c.Role,
		IsGuest:  c.IsGuest(),
	}, nil
}

// ProvideJWTIssuer initializes the EdDSA JWT issuer/verifier (#856).
func ProvideJWTIssuer(cfg *bootstrap.Config) (*infraJWT.Issuer, error) {
	return infraJWT.NewIssuer(infraJWT.Config{
		Env:        cfg.AppEnv,
		KeyFile:    cfg.JWTSigningKeyFile,
		SmokeToken: cfg.DemoSmokeToken,
	})
}

// ProvideUserTokenVerifier adapts the EdDSA JWT issuer for UserAuthMiddleware.
func ProvideUserTokenVerifier(issuer *infraJWT.Issuer) middleware.UserTokenVerifier {
	if issuer == nil {
		return nil
	}
	return jwtIssuerAdapter{issuer: issuer}
}

type refreshStoreAdapter struct {
	store *refreshRedis.Store
}

func (a refreshStoreAdapter) Issue(ctx context.Context, deviceID, userID, familyID, rawToken string, ttl time.Duration, now time.Time) error {
	return a.store.Issue(ctx, deviceID, userID, familyID, rawToken, ttl, now)
}

func (a refreshStoreAdapter) Rotate(ctx context.Context, rawToken, nextToken string, ttl time.Duration, now time.Time) (string, string, string, string, error) {
	res, err := a.store.Rotate(ctx, rawToken, nextToken, ttl, now)
	if err != nil {
		return "", "", "", "", err
	}
	return res.DeviceID, res.UserID, res.FamilyID, res.NextToken, nil
}

// ProvideDevicesController builds /v1/devices/* and /v1/auth/token/refresh (#856, 005/T006).
func ProvideDevicesController(uow ports.UnitOfWork, issuer *infraJWT.Issuer, refreshStore *refreshRedis.Store) *v1.DevicesController {
	svc := devicesUseCase.NewService(uow, jwtIssuerAdapter{issuer: issuer})
	if refreshStore != nil {
		svc = svc.WithRefreshStore(refreshStoreAdapter{store: refreshStore})
	}
	return v1.NewDevicesController(svc)
}

// ProvideAdminStatsController builds GET /admin/v1/stats (005/T021, INV-9).
func ProvideAdminStatsController(db *gorm.DB) *v1.AdminStatsController {
	return v1.NewAdminStatsController(adminUseCase.NewStatsService(infraAdmin.NewStatsRepository(db)))
}

// ProvideAuthOTPController builds /v1/auth/otp/send and /v1/auth/otp/verify (005).
func ProvideAuthOTPController(cfg *bootstrap.Config, db *gorm.DB, uow ports.UnitOfWork, issuer *infraJWT.Issuer, redisClient *infraRedis.Client, refreshStore *refreshRedis.Store) (*v1.AuthOTPController, error) {
	var (
		provider authUseCase.OTPProvider
		useFake  bool
	)
	switch cfg.OTPProvider {
	case "", "fake":
		provider = otpFake.NewProvider(slog.Default())
		useFake = true
	case "ferz":
		p, err := otpFerz.NewProvider(otpFerz.Config{
			BaseURL: cfg.FerzBaseURL,
			Token:   cfg.FerzToken,
			Timeout: cfg.FerzTimeout,
			Logger:  slog.Default(),
		})
		if err != nil {
			return nil, fmt.Errorf("wire otp ferz provider: %w", err)
		}
		provider = p
		useFake = false
	default:
		return nil, fmt.Errorf("unsupported OTP_PROVIDER %q", cfg.OTPProvider)
	}

	svc := authUseCase.NewOTPService(provider, jwtIssuerAdapter{issuer: issuer}, useFake)

	pepper := cfg.PhonePepper
	otpKey := cfg.OTPHMACKey
	if cfg.AppEnv != bootstrap.EnvProduction {
		if pepper == "" {
			pepper = "dev-phone-pepper-at-least-32-bytes"
		}
		if otpKey == "" {
			otpKey = "dev-otp-hmac-key-at-least-32-bytes"
		}
	}

	if redisClient != nil {
		store, err := otpRedis.NewStore(redisClient.Raw(), []byte(pepper), []byte(otpKey))
		if err != nil {
			return nil, fmt.Errorf("wire otp redis store: %w", err)
		}
		svc = svc.WithStore(store)
	}
	if refreshStore != nil {
		svc = svc.WithRefreshStore(refreshStoreAdapter{store: refreshStore})
	}
	if db != nil && uow != nil {
		hasher, err := infraCrypto.NewPhoneHasher([]byte(pepper))
		if err != nil {
			return nil, fmt.Errorf("wire otp phone hasher: %w", err)
		}
		kekRaw := cfg.KEK
		kekID := cfg.KEKID
		if cfg.AppEnv != bootstrap.EnvProduction {
			if kekRaw == "" {
				kekRaw = "dev-user-kek-at-least-32-bytes!!"
			}
			if kekID == "" {
				kekID = "dev-kek-v1"
			}
		}
		kekSum := sha256.Sum256([]byte(kekRaw))
		kekProv, err := infraEnvelope.NewLocalKEKProvider(kekID, kekSum[:])
		if err != nil {
			return nil, fmt.Errorf("wire otp kek provider: %w", err)
		}
		svc = svc.WithPersistence(uow, hasher, infraEnvelope.NewUserKeyring(kekProv))
	}

	return v1.NewAuthOTPController(svc), nil
}

// ProvideRouter initializes the Gin engine with all routes.
func ProvideRouter(
	cfg *bootstrap.Config,
	sysCtrl *controllers.SystemController,
	exCtrl *v1.ExamplesController,
	cryptoCtrl *v1.CryptoController,
	devicesCtrl *v1.DevicesController,
	adminStatsCtrl *v1.AdminStatsController,
	authOTPCtrl *v1.AuthOTPController,
	userVerifier middleware.UserTokenVerifier,
	classifyCtrl *v1.ClassifyController,
	feedbackCtrl *v1.FeedbackController,
	catalogCtrl *v1.CatalogController,
	catalogTelemetryCtrl *v1.CatalogTelemetryController,
	dictCtrl *v1.CatalogDictionaryController,
	searchCtrl *v1.SearchController,
	voiceCtrl *v1.VoiceController,
	jobsCtrl *v1.ClassifyJobsController,
	metrics *observability.Registry,
) *gin.Engine {
	return routes.SetupRouter(routes.RouterConfig{
		Env:                  cfg.AppEnv,
		SystemCtrl:           sysCtrl,
		ExamplesCtrl:         exCtrl,
		CryptoCtrl:           cryptoCtrl,
		DevicesCtrl:          devicesCtrl,
		AdminStatsCtrl:       adminStatsCtrl,
		AuthOTPCtrl:          authOTPCtrl,
		UserTokenVerifier:    userVerifier,
		ClassifyCtrl:         classifyCtrl,
		FeedbackCtrl:         feedbackCtrl,
		CatalogCtrl:          catalogCtrl,
		CatalogTelemetryCtrl: catalogTelemetryCtrl,
		DictionaryCtrl:       dictCtrl,
		SearchCtrl:           searchCtrl,
		VoiceCtrl:            voiceCtrl,
		ClassifyJobsCtrl:     jobsCtrl,
		Metrics:              metrics,
	})
}

var CoreSet = wire.NewSet(
	ProvideDatabase,
	ProvideRedisClient,
	ProvideRefreshStore,
	ProvideMetrics,
	ProvideAIClient,
	ProvideAIAdapter,
	ProvideHealthChecker,
	ProvideJWTIssuer,
	persistence.NewUnitOfWork,
)

var ExamplesSet = wire.NewSet(
	examples.NewAllocateUseCase,
	v1.NewExamplesController,
)

var PresentationSet = wire.NewSet(
	controllers.NewSystemController,
	ProvideCryptoController,
	ProvideUserTokenVerifier,
	ProvideDevicesController,
	ProvideAdminStatsController,
	ProvideAuthOTPController,
	ProvideClassifyController,
	ProvideFeedbackController,
	ProvideCatalogController,
	ProvideCatalogTelemetryController,
	ProvideDictionaryController,
	ProvideSearchController,
	ProvideVoiceController,
	ProvideClassifyJobsController,
	ProvideRouter,
)
