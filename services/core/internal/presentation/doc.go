// Package presentation delivers HTTP REST controllers, middleware, and request/response serialization.
//
// Layer: Presentation
// Permitted Imports: internal/usecase, internal/domain, internal/kernel, gin.
// Forbidden Imports: infrastructure/persistence (controllers never query DB directly).
package presentation
