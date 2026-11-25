package exceptions

import (
	"fmt"
	"strings"
)

// InvalidParam represents a single invalid parameter/field in a validation failure.
type InvalidParam struct {
	Name   string `json:"name"`
	Reason string `json:"reason"`
}

// ValidationError represents an input or business validation failure (RFC 7807 422).
type ValidationError struct {
	Message       string         `json:"message"`
	InvalidParams []InvalidParam `json:"invalid_params,omitempty"`
}

func NewValidationError(message string, params ...InvalidParam) *ValidationError {
	return &ValidationError{
		Message:       message,
		InvalidParams: params,
	}
}

func (e *ValidationError) Error() string {
	if len(e.InvalidParams) == 0 {
		return e.Message
	}
	var b strings.Builder
	b.WriteString(e.Message)
	b.WriteString(": [")
	for i, p := range e.InvalidParams {
		if i > 0 {
			b.WriteString(", ")
		}
		fmt.Fprintf(&b, "%s: %s", p.Name, p.Reason)
	}
	b.WriteString("]")
	return b.String()
}

// NotFoundError represents a requested resource not found (RFC 7807 404).
type NotFoundError struct {
	Resource string `json:"resource,omitempty"`
	Message  string `json:"message"`
}

func NewNotFoundError(resource, message string) *NotFoundError {
	return &NotFoundError{
		Resource: resource,
		Message:  message,
	}
}

func (e *NotFoundError) Error() string {
	if e.Resource != "" {
		return fmt.Sprintf("%s not found: %s", e.Resource, e.Message)
	}
	return e.Message
}

// ConflictError represents a state conflict or duplicate resource (RFC 7807 409).
type ConflictError struct {
	Message string `json:"message"`
}

func NewConflictError(message string) *ConflictError {
	return &ConflictError{Message: message}
}

func (e *ConflictError) Error() string {
	return e.Message
}

// UnauthorizedError represents missing, invalid, or expired credentials (RFC 7807 401).
type UnauthorizedError struct {
	Message string `json:"message"`
}

func NewUnauthorizedError(message string) *UnauthorizedError {
	return &UnauthorizedError{Message: message}
}

func (e *UnauthorizedError) Error() string {
	return e.Message
}

// ForbiddenError represents authenticated user lacking required permissions/role (RFC 7807 403).
type ForbiddenError struct {
	Message string `json:"message"`
}

func NewForbiddenError(message string) *ForbiddenError {
	return &ForbiddenError{Message: message}
}

func (e *ForbiddenError) Error() string {
	return e.Message
}

// MethodNotAllowedError represents an unsupported HTTP method for a route (RFC 7807 405).
type MethodNotAllowedError struct {
	Message string `json:"message"`
}

func NewMethodNotAllowedError(message string) *MethodNotAllowedError {
	return &MethodNotAllowedError{Message: message}
}

func (e *MethodNotAllowedError) Error() string {
	return e.Message
}
