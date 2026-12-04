package v1

import (
	"context"
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/auth"
)

// OTPAuthenticator is the use case behind /v1/auth/otp/send and /v1/auth/otp/verify.
type OTPAuthenticator interface {
	Send(ctx context.Context, req auth.SendOTPRequest) (*auth.SendOTPResponse, error)
	Verify(ctx context.Context, deviceID string, req auth.VerifyOTPRequest) (*auth.VerifyOTPResponse, error)
}

// AuthOTPController serves /v1/auth/otp/send and /v1/auth/otp/verify (feature 005).
type AuthOTPController struct {
	svc OTPAuthenticator
}

// NewAuthOTPController creates an AuthOTPController.
func NewAuthOTPController(svc OTPAuthenticator) *AuthOTPController {
	return &AuthOTPController{svc: svc}
}

type otpProblemDocument struct {
	controllers.ProblemDocument
	RemainingAttempts int `json:"remaining_attempts"`
}

// Send handles POST /v1/auth/otp/send.
func (ctrl *AuthOTPController) Send(c *gin.Context) {
	req := controllers.Receive[auth.SendOTPRequest](c)
	resp, err := ctrl.svc.Send(c.Request.Context(), req)
	if err != nil {
		if errors.Is(err, auth.ErrOTPResendTooSoon) {
			c.Header("Retry-After", "60")
			controllers.RenderProblem(c, http.StatusTooManyRequests, "too-many-requests", err.Error(), nil)
			return
		}
		panic(err)
	}
	c.Header("RateLimit-Limit", "5")
	c.Header("RateLimit-Remaining", "4")
	c.Header("RateLimit-Reset", "60")
	c.JSON(http.StatusAccepted, resp)
}

// Verify handles POST /v1/auth/otp/verify.
func (ctrl *AuthOTPController) Verify(c *gin.Context) {
	req := controllers.Receive[auth.VerifyOTPRequest](c)
	deviceID := c.GetString("device_id")
	resp, err := ctrl.svc.Verify(c.Request.Context(), deviceID, req)
	if err != nil {
		if errors.Is(err, auth.ErrOTPExpiredOrBurned) {
			controllers.RenderProblem(c, http.StatusGone, "otp-expired", err.Error(), nil)
			return
		}
		var invalidOTP *auth.InvalidOTPError
		if errors.As(err, &invalidOTP) {
			doc := controllers.BuildProblem(c, http.StatusUnprocessableEntity, "otp-invalid", err.Error(), nil)
			c.Header("Content-Type", controllers.ContentTypeProblemJSON)
			c.JSON(http.StatusUnprocessableEntity, otpProblemDocument{
				ProblemDocument:   doc,
				RemainingAttempts: invalidOTP.RemainingAttempts,
			})
			return
		}
		panic(err)
	}
	c.JSON(http.StatusOK, resp)
}
