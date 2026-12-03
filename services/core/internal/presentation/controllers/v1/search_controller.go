package v1

import (
	"context"
	"errors"
	"net/http"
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
	uc SearchInterpreter
}

// NewSearchController creates a SearchController.
func NewSearchController(uc SearchInterpreter) *SearchController {
	return &SearchController{uc: uc}
}

// Interpret handles POST /v1/search/interpret.
func (ctrl *SearchController) Interpret(c *gin.Context) {
	if strings.TrimSpace(c.GetString("device_id")) == "" && strings.TrimSpace(c.GetString("user_id")) == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authentication required", nil)
		return
	}
	req := controllers.Receive[search.InterpretRequest](c)
	resp, err := ctrl.uc.Execute(c.Request.Context(), req)
	if err != nil {
		if errors.Is(err, search.ErrSearchUnavailable) {
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "", nil)
			return
		}
		panic(err)
	}
	c.JSON(http.StatusOK, resp)
}
