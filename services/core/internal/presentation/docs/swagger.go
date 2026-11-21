package docs

import (
	"embed"
	"io"
	"io/fs"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/api"
)

//go:embed swagger-ui/*
var swaggerUIFS embed.FS

// RegisterDocs mounts the Swagger UI assets and OpenAPI document when permitted.
func RegisterDocs(r *gin.Engine, env string) {
	if !IsDocsAllowed(env) {
		return
	}

	subFS, err := fs.Sub(swaggerUIFS, "swagger-ui")
	if err != nil {
		panic(err)
	}
	fileServer := http.FileServer(http.FS(subFS))

	indexFile, err := subFS.Open("index.html")
	if err != nil {
		panic(err)
	}
	defer indexFile.Close()
	indexBytes, err := io.ReadAll(indexFile)
	if err != nil {
		panic(err)
	}

	r.GET("/docs", func(c *gin.Context) {
		c.Data(http.StatusOK, "text/html; charset=utf-8", indexBytes)
	})

	r.GET("/docs/*filepath", func(c *gin.Context) {
		filepath := c.Param("filepath")
		if filepath == "/openapi.yaml" {
			c.Data(http.StatusOK, "application/yaml", api.OpenAPISpec)
			return
		}
		if filepath == "/" || filepath == "/index.html" {
			c.Data(http.StatusOK, "text/html; charset=utf-8", indexBytes)
			return
		}
		c.Request.URL.Path = filepath
		fileServer.ServeHTTP(c.Writer, c.Request)
	})
}

// IsDocsAllowed returns true when the environment allows API documentation.
func IsDocsAllowed(env string) bool {
	norm := strings.ToLower(strings.TrimSpace(env))
	if norm == "production" || norm == "prod" {
		return false
	}
	return true
}
