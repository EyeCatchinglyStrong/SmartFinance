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

// FeedbackSubmitter is the use case behind POST /v1/feedback.
type FeedbackSubmitter interface {
	Submit(ctx context.Context, caller classify.Caller, req classify.FeedbackRequest) error
}

// FeedbackController serves POST /v1/feedback (feature 007, FR-023).
type FeedbackController struct {
	uc FeedbackSubmitter
}

// NewFeedbackController creates a FeedbackController.
func NewFeedbackController(uc FeedbackSubmitter) *FeedbackController {
	return &FeedbackController{uc: uc}
}

// Submit handles POST /v1/feedback.
func (ctrl *FeedbackController) Submit(c *gin.Context) {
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

	req := controllers.Receive[classify.FeedbackRequest](c)
	req.IdempotencyKey = strings.TrimSpace(c.GetHeader("Idempotency-Key"))

	if err := ctrl.uc.Submit(c.Request.Context(), caller, req); err != nil {
		if q, ok := classify.IsQuotaExceeded(err); ok {
			c.Header("Retry-After", strconv.Itoa(int(math.Ceil(q.RetryAfter.Seconds()))))
			c.Header("RateLimit-Limit", strconv.Itoa(q.Limit))
			c.Header("RateLimit-Remaining", strconv.Itoa(q.Remaining))
			c.Header("RateLimit-Reset", strconv.Itoa(int(math.Ceil(q.RetryAfter.Seconds()))))
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "", nil)
			return
		}
		panic(err)
	}
	c.Status(http.StatusAccepted)
}
