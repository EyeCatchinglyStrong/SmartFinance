package v1

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"math"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/voice"
)

// VoiceMaxBodyBytes bounds POST /v1/voice/label: a 1 MiB recording plus the JSON
// part and the multipart framing around them. Routes register it as an override
// of the default body limit.
const VoiceMaxBodyBytes int64 = 2 << 20

// multipartMemory is how much of the body is buffered in memory before the rest
// spills to a temporary file. Audio is capped at 1 MiB, so everything normally
// stays in memory.
const multipartMemory int64 = 2 << 20

// VoiceLabeller is the use case behind POST /v1/voice/label.
type VoiceLabeller interface {
	Execute(ctx context.Context, req voice.LabelRequest, audio *voice.Audio, requestID string) (*voice.LabelResponse, error)
}

// VoiceController serves POST /v1/voice/label.
type VoiceController struct {
	uc      VoiceLabeller
	limiter DeviceLimiter
}

// NewVoiceController creates a VoiceController. Each call can cost a transcription
// and an LLM answer, so a device gets a limit; a nil limiter means none.
func NewVoiceController(uc VoiceLabeller, limiter DeviceLimiter) *VoiceController {
	return &VoiceController{uc: uc, limiter: limiter}
}

// Label handles POST /v1/voice/label. The body is multipart: a JSON "request"
// part and an optional binary "audio" part.
func (ctrl *VoiceController) Label(c *gin.Context) {
	caller := strings.TrimSpace(c.GetString("device_id"))
	if caller == "" {
		caller = strings.TrimSpace(c.GetString("user_id"))
	}
	if caller == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authentication required", nil)
		return
	}
	// Before the body is read, so a refused call costs nothing.
	if ctrl.limiter != nil {
		if ok, retry := ctrl.limiter.Allow(caller); !ok {
			c.Header("Retry-After", strconv.Itoa(int(math.Ceil(retry.Seconds()))))
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "", nil)
			return
		}
	}

	req, audio, ok := readMultipart(c)
	if !ok {
		return
	}

	resp, err := ctrl.uc.Execute(c.Request.Context(), req, audio, c.GetString("request_id"))
	if err != nil {
		switch {
		case errors.Is(err, voice.ErrAudioTooLarge):
			controllers.RenderProblem(c, http.StatusRequestEntityTooLarge, "payload-too-large",
				"recording is longer than the 1 MiB limit", nil)
		case errors.Is(err, voice.ErrVoiceUnavailable):
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "", nil)
		default:
			controllers.RenderError(c, err)
		}
		return
	}
	c.JSON(http.StatusOK, resp)
}

// readMultipart reads the two parts. It renders the problem response itself and
// reports whether the caller should go on.
func readMultipart(c *gin.Context) (voice.LabelRequest, *voice.Audio, bool) {
	var req voice.LabelRequest

	if err := c.Request.ParseMultipartForm(multipartMemory); err != nil {
		// A body over the route limit surfaces here, since this is the first read.
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			controllers.RenderProblem(c, http.StatusRequestEntityTooLarge, "payload-too-large",
				"request body exceeds maximum allowed size", nil)
			return req, nil, false
		}
		controllers.RenderProblem(c, http.StatusUnsupportedMediaType, "unsupported-media-type",
			"body must be multipart/form-data with a JSON request part", nil)
		return req, nil, false
	}
	defer func() {
		if c.Request.MultipartForm != nil {
			// Removes any part that spilled to a temporary file. Audio is not kept
			// anywhere once the request is answered.
			_ = c.Request.MultipartForm.RemoveAll()
		}
	}()

	raw := c.Request.FormValue("request")
	if strings.TrimSpace(raw) == "" {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed",
			"the request part is required", nil)
		return req, nil, false
	}
	decoder := json.NewDecoder(strings.NewReader(raw))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed",
			"the request part is not valid JSON for VoiceLabelRequest", nil)
		return req, nil, false
	}

	file, header, err := c.Request.FormFile("audio")
	if err != nil {
		// No audio part: a transcript-only request. The use case decides whether
		// that is enough.
		return req, nil, true
	}
	defer func() { _ = file.Close() }()

	// One byte past the limit is read on purpose, so an oversized recording is a
	// 413 rather than a silent truncation.
	bytes, err := io.ReadAll(io.LimitReader(file, voice.MaxAudioBytes+1))
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed",
			"the audio part could not be read", nil)
		return req, nil, false
	}
	return req, &voice.Audio{Bytes: bytes, MimeType: audioMimeType(header.Header.Get("Content-Type"))}, true
}

// audioMimeType drops any parameters from the part's content type ("audio/webm;
// codecs=opus" is audio/webm) and normalizes the case.
func audioMimeType(v string) string {
	if i := strings.IndexByte(v, ';'); i >= 0 {
		v = v[:i]
	}
	return strings.ToLower(strings.TrimSpace(v))
}
