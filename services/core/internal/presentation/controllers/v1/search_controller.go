package v1

import (
	"context"
	"errors"
	"math"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
)

// SearchInterpreter is the use case behind POST /v1/search/interpret.
type SearchInterpreter interface {
	Execute(ctx context.Context, req search.InterpretRequest) (*search.InterpretResponse, error)
}

// SearchController serves POST /v1/search/interpret.
type SearchController struct {
	uc      SearchInterpreter
	limiter DeviceLimiter
}

// NewSearchController creates a SearchController. A call can cost an LLM answer, so
// a device gets a limit; a nil limiter means none.
func NewSearchController(uc SearchInterpreter, limiter DeviceLimiter) *SearchController {
	return &SearchController{uc: uc, limiter: limiter}
}

// Interpret handles POST /v1/search/interpret.
func (ctrl *SearchController) Interpret(c *gin.Context) {
	caller := strings.TrimSpace(c.GetString("device_id"))
	if caller == "" {
		caller = strings.TrimSpace(c.GetString("user_id"))
	}
	if caller == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authentication required", nil)
		return
	}
	if ctrl.limiter != nil {
		if ok, retry := ctrl.limiter.Allow(caller); !ok {
			c.Header("Retry-After", strconv.Itoa(int(math.Ceil(retry.Seconds()))))
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "", nil)
			return
		}
	}
	req := controllers.Receive[search.InterpretRequest](c)
	resp, err := ctrl.uc.Execute(c.Request.Context(), req)
	if err != nil {
		if errors.Is(err, search.ErrSearchUnavailable) {
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "search-unavailable", "", nil)
			return
		}
		panic(err)
	}
	c.JSON(http.StatusOK, resp)
}
