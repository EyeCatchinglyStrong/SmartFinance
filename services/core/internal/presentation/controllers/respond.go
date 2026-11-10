package controllers

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// Respond writes a JSON response with the given status code.
func Respond(c *gin.Context, status int, data any) {
	if data == nil {
		c.Status(status)
		return
	}
	c.JSON(status, data)
}

// RespondOK writes an HTTP 200 JSON response.
func RespondOK(c *gin.Context, data any) {
	Respond(c, http.StatusOK, data)
}

// RespondCreated writes an HTTP 201 JSON response.
func RespondCreated(c *gin.Context, data any) {
	Respond(c, http.StatusCreated, data)
}

// RespondAccepted writes an HTTP 202 JSON response.
func RespondAccepted(c *gin.Context, data any) {
	Respond(c, http.StatusAccepted, data)
}

// RespondNoContent writes an HTTP 204 response.
func RespondNoContent(c *gin.Context) {
	c.Status(http.StatusNoContent)
}
