package api

import _ "embed"

// OpenAPISpec is the embedded OpenAPI 3.0 specification for SmartFinance Core API.
//
//go:embed openapi.yaml
var OpenAPISpec []byte
