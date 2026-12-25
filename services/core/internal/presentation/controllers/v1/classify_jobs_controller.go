package v1

import (
	"context"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

// ClassifyJobsExecutor is the use case behind /v1/classify/jobs.
type ClassifyJobsExecutor interface {
	Create(ctx context.Context, caller classify.Caller, req classify.Request) (*classify.JobStatus, error)
	Get(ctx context.Context, caller classify.Caller, jobID string) (*classify.JobStatus, error)
}

// ClassifyJobsController serves the async classification endpoints (007 FR-021).
type ClassifyJobsController struct {
	uc ClassifyJobsExecutor
}

// NewClassifyJobsController creates a ClassifyJobsController.
func NewClassifyJobsController(uc ClassifyJobsExecutor) *ClassifyJobsController {
	return &ClassifyJobsController{uc: uc}
}

func jobCaller(c *gin.Context) (classify.Caller, bool) {
	deviceID := strings.TrimSpace(c.GetString("device_id"))
	if deviceID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "device token required", nil)
		return classify.Caller{}, false
	}
	return classify.Caller{
		DeviceID: deviceID,
		UserID:   strings.TrimSpace(c.GetString("user_id")),
		Guest:    c.GetBool("is_guest") || strings.EqualFold(c.GetString("role"), "guest"),
	}, true
}

// Create handles POST /v1/classify/jobs and answers 202 with a Location header.
func (ctrl *ClassifyJobsController) Create(c *gin.Context) {
	caller, ok := jobCaller(c)
	if !ok {
		return
	}
	req := controllers.Receive[classify.Request](c)
	req.IdempotencyKey = strings.TrimSpace(c.GetHeader("Idempotency-Key"))

	st, err := ctrl.uc.Create(c.Request.Context(), caller, req)
	if err != nil {
		panic(err) // Recovery renders domain errors as problem documents
	}
	c.Header("Location", "/v1/classify/jobs/"+st.JobID)
	c.JSON(http.StatusAccepted, st)
}

// Get handles GET /v1/classify/jobs/:job_id. Only the creating device gets the
// job; anyone else gets 404.
func (ctrl *ClassifyJobsController) Get(c *gin.Context) {
	caller, ok := jobCaller(c)
	if !ok {
		return
	}
	st, err := ctrl.uc.Get(c.Request.Context(), caller, c.Param("job_id"))
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusOK, st)
}
