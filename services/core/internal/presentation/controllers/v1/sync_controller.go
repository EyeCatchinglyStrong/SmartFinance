package v1

import (
	"errors"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	syncuc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/sync"
)

// SyncController exposes /v1/sync/* endpoints (016).
type SyncController struct {
	svc *syncuc.Service
}

// NewSyncController constructs a SyncController.
func NewSyncController(svc *syncuc.Service) *SyncController {
	return &SyncController{svc: svc}
}

func (ctrl *SyncController) authContext(c *gin.Context) (uuidv7.UUID, uuidv7.UUID, bool, bool) {
	rawUID := strings.TrimSpace(c.GetString("user_id"))
	if rawUID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authenticated user required", nil)
		return uuidv7.UUID{}, uuidv7.UUID{}, false, false
	}
	uid, err := uuidv7.Parse(rawUID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "invalid user identity", nil)
		return uuidv7.UUID{}, uuidv7.UUID{}, false, false
	}
	var devID uuidv7.UUID
	if rawDev := strings.TrimSpace(c.GetString("device_id")); rawDev != "" {
		if parsed, err := uuidv7.Parse(rawDev); err == nil {
			devID = parsed
		}
	}
	isGuest := c.GetBool("is_guest") || strings.EqualFold(c.GetString("role"), "guest")
	return uid, devID, isGuest, true
}

func mapSyncErr(c *gin.Context, err error) {
	switch {
	case errors.Is(err, syncuc.ErrGuestForbidden):
		controllers.RenderProblem(c, http.StatusForbidden, "forbidden", err.Error(), nil)
	case errors.Is(err, syncuc.ErrBatchTooLarge), errors.Is(err, syncuc.ErrInvalidTable),
		errors.Is(err, syncuc.ErrInvalidFields), errors.Is(err, syncuc.ErrClockSkew),
		errors.Is(err, syncuc.ErrInvalidAmount):
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", err.Error(), nil)
	default:
		controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "unexpected sync error", nil)
	}
}

// Push handles POST /v1/sync/push.
func (ctrl *SyncController) Push(c *gin.Context) {
	uid, devID, isGuest, ok := ctrl.authContext(c)
	if !ok {
		return
	}
	var req struct {
		Items []syncuc.PushItem `json:"items"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	res, err := ctrl.svc.Push(c.Request.Context(), uid, devID, isGuest, req.Items)
	if err != nil {
		mapSyncErr(c, err)
		return
	}
	c.JSON(http.StatusOK, res)
}

// Pull handles GET /v1/sync/pull.
func (ctrl *SyncController) Pull(c *gin.Context) {
	uid, devID, isGuest, ok := ctrl.authContext(c)
	if !ok {
		return
	}
	afterSeq, _ := strconv.ParseInt(c.DefaultQuery("after_seq", "0"), 10, 64)
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "100"))
	res, err := ctrl.svc.Pull(c.Request.Context(), uid, devID, isGuest, afterSeq, limit)
	if err != nil {
		mapSyncErr(c, err)
		return
	}
	c.JSON(http.StatusOK, res)
}

// Status handles GET /v1/sync/status.
func (ctrl *SyncController) Status(c *gin.Context) {
	uid, _, isGuest, ok := ctrl.authContext(c)
	if !ok {
		return
	}
	st, err := ctrl.svc.Status(c.Request.Context(), uid, isGuest)
	if err != nil {
		mapSyncErr(c, err)
		return
	}
	c.JSON(http.StatusOK, st)
}
