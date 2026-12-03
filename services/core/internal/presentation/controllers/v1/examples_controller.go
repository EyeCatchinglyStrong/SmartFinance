package v1

import (
	"fmt"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

// ExamplesController handles example and reference endpoints.
type ExamplesController struct {
	allocateUseCase examples.AllocateUseCase
}

// NewExamplesController creates a new ExamplesController.
func NewExamplesController(allocateUseCase examples.AllocateUseCase) *ExamplesController {
	return &ExamplesController{
		allocateUseCase: allocateUseCase,
	}
}

// AllocateMoney handles POST /v1/_examples/money:allocate.
func (c *ExamplesController) AllocateMoney(ctx *gin.Context) {
	req := controllers.Receive[examples.AllocateRequest](ctx)
	res, err := c.allocateUseCase.Execute(ctx.Request.Context(), req)
	if err != nil {
		panic(err)
	}
	controllers.RespondOK(ctx, res)
}

// TestError handles GET /v1/_examples/error. It panics on purpose so the
// Recovery middleware reports an unhandled error to the error tracker (001
// T097, rubric 27). The message is unique per call so the event is easy to
// find. It is only registered outside production.
func (c *ExamplesController) TestError(ctx *gin.Context) {
	panic(fmt.Errorf("Sentry test error %d", time.Now().UnixNano())) //nolint:staticcheck // capitalised on purpose: this is the label to search for
}
