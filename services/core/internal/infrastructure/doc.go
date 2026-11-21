// Package infrastructure implements domain ports using concrete technical drivers (PostgreSQL/GORM, RabbitMQ, Redis, gRPC).
//
// Layer: Infrastructure
// Permitted Imports: internal/domain, internal/kernel, external drivers (gorm, amqp, redis, grpc).
// Forbidden Imports: presentation, usecase.
package infrastructure
