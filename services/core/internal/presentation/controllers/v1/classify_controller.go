package v1

import (
	"context"
	"math"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

// ClassifyExecutor is the use case behind POST /v1/classify.
type ClassifyExecutor interface {
	Execute(ctx context.Context, caller classify.Caller, req classify.Request) (*classify.Result, error)
}

// ClassifyController serves POST /v1/classify (feature 007, FR-020).
type ClassifyController struct {
	uc ClassifyExecutor
}

// NewClassifyController creates a ClassifyController.
func NewClassifyController(uc ClassifyExecutor) *ClassifyController {
	return &ClassifyController{uc: uc}
}

// Classify handles POST /v1/classify.
//
// The caller is the device behind the token: quota and idempotency are per
// device. The response body is written exactly as the use case produced it, so
// a replay under the same Idempotency-Key is byte for byte the first answer.
func (ctrl *ClassifyController) Classify(c *gin.Context) {
	deviceID := strings.TrimSpace(c.GetString("device_id"))
	if deviceID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "device token required", nil)
		return
	}
	caller := classify.Caller{
		DeviceID: deviceID,
		UserID:   strings.TrimSpace(c.GetString("user_id")),
		Guest:    c.GetBool("is_guest") || strings.EqualFold(c.GetString("role"), "guest"),
	}

	req := controllers.Receive[classify.Request](c)
	req.IdempotencyKey = strings.TrimSpace(c.GetHeader("Idempotency-Key"))

	res, err := ctrl.uc.Execute(c.Request.Context(), caller, req)
	if err != nil {
		if q, ok := classify.IsQuotaExceeded(err); ok {
			c.Header("Retry-After", strconv.Itoa(int(math.Ceil(q.RetryAfter.Seconds()))))
			c.Header("RateLimit-Limit", strconv.Itoa(q.Limit))
			c.Header("RateLimit-Remaining", strconv.Itoa(q.Remaining))
			c.Header("RateLimit-Reset", strconv.Itoa(int(math.Ceil(q.RetryAfter.Seconds()))))
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "", nil)
			return
		}
		panic(err) // Recovery renders domain errors as problem documents
	}
	c.Header("RateLimit-Remaining", strconv.Itoa(res.Remaining))
	c.Data(http.StatusOK, "application/json; charset=utf-8", res.Body)
}
