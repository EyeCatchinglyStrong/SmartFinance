package v1

import (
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
