package v1

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

// DeviceRegistrar is the use case behind /v1/devices/* and /v1/auth/token/refresh.
type DeviceRegistrar interface {
	Challenge(ctx context.Context) (*devices.ChallengeResponse, error)
	Register(ctx context.Context, req devices.RegisterRequest) (*devices.RegisterResponse, error)
	Refresh(ctx context.Context, req devices.RefreshRequest) (*devices.TokenPair, error)
}

// DevicesController serves /v1/devices/challenge, /v1/devices/register, and /v1/auth/token/refresh (#856).
type DevicesController struct {
	svc DeviceRegistrar
}

// NewDevicesController creates a DevicesController.
func NewDevicesController(svc DeviceRegistrar) *DevicesController {
	return &DevicesController{svc: svc}
}

// Challenge handles POST /v1/devices/challenge.
func (ctrl *DevicesController) Challenge(c *gin.Context) {
	resp, err := ctrl.svc.Challenge(c.Request.Context())
	if err != nil {
		panic(err)
	}
	c.Header("RateLimit-Limit", "60")
	c.Header("RateLimit-Remaining", "59")
	c.Header("RateLimit-Reset", "60")
	c.JSON(http.StatusOK, resp)
}

// Register handles POST /v1/devices/register.
func (ctrl *DevicesController) Register(c *gin.Context) {
	req := controllers.Receive[devices.RegisterRequest](c)
	resp, err := ctrl.svc.Register(c.Request.Context(), req)
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusCreated, resp)
}

// Refresh handles POST /v1/auth/token/refresh.
func (ctrl *DevicesController) Refresh(c *gin.Context) {
	req := controllers.Receive[devices.RefreshRequest](c)
	pair, err := ctrl.svc.Refresh(c.Request.Context(), req)
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusOK, pair)
}
