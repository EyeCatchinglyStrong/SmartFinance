package v1

import (
	"errors"
	"fmt"
	"net/http"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
)

var symbolsRegex = regexp.MustCompile(`^[A-Z0-9]{2,10}(,[A-Z0-9]{2,10}){0,19}$`)

// CryptoWalletRefRequest represents a wallet reference in the balances request.
type CryptoWalletRefRequest struct {
	Chain   string `json:"chain" validate:"required,oneof=evm bitcoin tron"`
	Network string `json:"network" validate:"required,oneof=ethereum arbitrum polygon bsc bitcoin tron"`
	Address string `json:"address" validate:"required,min=26,max=90"`
}

// CryptoBalancesRequest represents the POST /v1/crypto/balances request body.
type CryptoBalancesRequest struct {
	Wallets []CryptoWalletRefRequest `json:"wallets" validate:"required,min=1,max=20,dive"`
}

// CryptoBalancesResponse represents the POST /v1/crypto/balances response body.
type CryptoBalancesResponse struct {
	Results []ports.WalletBalanceResult `json:"results"`
}

// CryptoPricesResponse represents the GET /v1/crypto/prices response body.
type CryptoPricesResponse struct {
	USDTIRRMinor string              `json:"usdt_irr_minor"`
	IsStale      bool                `json:"is_stale"`
	PricedAt     string              `json:"priced_at"`
	Prices       []ports.CryptoPrice `json:"prices"`
}

// CryptoDeviceLimiter enforces the per-device limits of the crypto endpoints.
type CryptoDeviceLimiter interface {
	AllowBalances(deviceID string) (bool, time.Duration)
	AllowPrices(deviceID string) (bool, time.Duration)
}

// CryptoController handles /v1/crypto endpoints (INV-8, INV-10).
type CryptoController struct {
	balancesUseCase *cryptoUseCase.BalancesUseCase
	pricesUseCase   *cryptoUseCase.PricesUseCase
	deviceLimiter   CryptoDeviceLimiter
}

// NewCryptoController creates a new CryptoController.
func NewCryptoController(
	balancesUseCase *cryptoUseCase.BalancesUseCase,
	pricesUseCase *cryptoUseCase.PricesUseCase,
	deviceLimiter CryptoDeviceLimiter,
) *CryptoController {
	if deviceLimiter == nil {
		deviceLimiter = infraCrypto.NewDeviceRateLimiter()
	}
	return &CryptoController{
		balancesUseCase: balancesUseCase,
		pricesUseCase:   pricesUseCase,
		deviceLimiter:   deviceLimiter,
	}
}

// GetBalances handles POST /v1/crypto/balances. The route group must run
// middleware.UserAuthMiddleware first.
func (c *CryptoController) GetBalances(ctx *gin.Context) {
	deviceID := c.getDeviceID(ctx)
	allowed, retryAfter := c.deviceLimiter.AllowBalances(deviceID)
	if !allowed {
		ctx.Header("Retry-After", strconv.Itoa(int(retryAfter.Seconds())))
		ctx.Header("RateLimit-Limit", "30")
		ctx.Header("RateLimit-Remaining", "0")
		controllers.RenderProblem(ctx, http.StatusTooManyRequests, "rate-limited", "Rate limit exceeded (30 requests/hour). Please try again later.", nil)
		return
	}

	req := controllers.Receive[CryptoBalancesRequest](ctx)

	wallets := make([]ports.WalletRef, len(req.Wallets))
	for i, w := range req.Wallets {
		if !isValidChainNetwork(w.Chain, w.Network) {
			panic(exceptions.NewValidationError("", exceptions.InvalidParam{
				Name:   fmt.Sprintf("wallets[%d].network", i),
				Reason: fmt.Sprintf("network %q is not valid for chain %q", w.Network, w.Chain),
			}))
		}
		wallets[i] = ports.WalletRef{
			Chain:   w.Chain,
			Network: w.Network,
			Address: w.Address,
		}
	}

	results, hasStale, err := c.balancesUseCase.Execute(ctx.Request.Context(), wallets)
	if err != nil {
		if errors.Is(err, cryptoUseCase.ErrAllProvidersUnavailable) {
			controllers.RenderProblem(ctx, http.StatusServiceUnavailable, "service-unavailable", "All crypto providers are unavailable.", nil)
			return
		}
		panic(err)
	}

	if hasStale {
		ctx.Header("X-Cache-Stale", "true")
	} else {
		ctx.Header("X-Cache-Stale", "false")
	}

	controllers.RespondOK(ctx, CryptoBalancesResponse{
		Results: results,
	})
}

// GetPrices handles GET /v1/crypto/prices.
func (c *CryptoController) GetPrices(ctx *gin.Context) {
	deviceID := c.getDeviceID(ctx)
	allowed, retryAfter := c.deviceLimiter.AllowPrices(deviceID)
	if !allowed {
		ctx.Header("Retry-After", strconv.Itoa(int(retryAfter.Seconds())))
		ctx.Header("RateLimit-Limit", "60")
		ctx.Header("RateLimit-Remaining", "0")
		controllers.RenderProblem(ctx, http.StatusTooManyRequests, "rate-limited", "Rate limit exceeded (60 requests/hour). Please try again later.", nil)
		return
	}

	symbolsQuery := ctx.Query("symbols")
	if symbolsQuery == "" || !symbolsRegex.MatchString(symbolsQuery) {
		panic(exceptions.NewValidationError("invalid query parameters", exceptions.InvalidParam{
			Name:   "symbols",
			Reason: "symbols parameter is required and must match pattern ^[A-Z0-9]{2,10}(,[A-Z0-9]{2,10}){0,19}$",
		}))
	}

	symbolList := strings.Split(symbolsQuery, ",")
	res, isStale, err := c.pricesUseCase.Execute(ctx.Request.Context(), symbolList)
	if err != nil {
		if errors.Is(err, cryptoUseCase.ErrAllProvidersUnavailable) {
			controllers.RenderProblem(ctx, http.StatusServiceUnavailable, "service-unavailable", "All crypto providers are unavailable.", nil)
			return
		}
		panic(err)
	}

	if isStale {
		ctx.Header("X-Cache-Stale", "true")
	} else {
		ctx.Header("X-Cache-Stale", "false")
	}

	controllers.RespondOK(ctx, CryptoPricesResponse{
		USDTIRRMinor: res.USDTIRRMinor,
		IsStale:      res.IsStale,
		PricedAt:     res.PricedAt.Format(time.RFC3339),
		Prices:       res.Prices,
	})
}

// getDeviceID returns the device id from the verified JWT. UserAuthMiddleware
// sets it on the route group; it is the only source for rate-limit keys, so a
// caller cannot pick its own bucket with a header (TD-001).
func (c *CryptoController) getDeviceID(ctx *gin.Context) string {
	deviceID := strings.TrimSpace(ctx.GetString("device_id"))
	if deviceID == "" {
		panic(exceptions.NewUnauthorizedError("Bearer authentication token is required"))
	}
	return deviceID
}

func isValidChainNetwork(chain, network string) bool {
	switch chain {
	case "evm":
		return network == "ethereum" || network == "arbitrum" || network == "polygon" || network == "bsc"
	case "bitcoin":
		return network == "bitcoin"
	case "tron":
		return network == "tron"
	default:
		return false
	}
}
