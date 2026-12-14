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
	CreateCaptcha() (*auth.AltchaChallenge, error)
	GetMe(userID string) (*auth.Me, error)
	Logout(deviceID string) error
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
		if errors.Is(err, auth.ErrOTPDeliveryUnavailable) {
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "otp-delivery-unavailable", err.Error(), nil)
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

// Captcha handles GET /v1/auth/captcha.
func (ctrl *AuthOTPController) Captcha(c *gin.Context) {
	ch, err := ctrl.svc.CreateCaptcha()
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusOK, ch)
}

// Logout handles POST /v1/auth/logout.
func (ctrl *AuthOTPController) Logout(c *gin.Context) {
	if err := ctrl.svc.Logout(c.GetString("device_id")); err != nil {
		panic(err)
	}
	c.Status(http.StatusNoContent)
}

// Me handles GET /v1/me (403 for guest tokens).
func (ctrl *AuthOTPController) Me(c *gin.Context) {
	if c.GetBool("is_guest") {
		controllers.RenderProblem(c, http.StatusForbidden, "forbidden", "guest tokens cannot access /v1/me", nil)
		return
	}
	me, err := ctrl.svc.GetMe(c.GetString("user_id"))
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusOK, me)
}
