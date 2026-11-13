//go:build tools

// Package tools pins Go modules that upcoming infrastructure code will import
// (RabbitMQ publisher/consumer, Redis, circuit breaker, Sentry, JSON
// canonicalization for catalog signing, integration test containers). The build tag keeps this file out of normal builds while
// `go mod tidy` still sees the imports, so the requirements and go.sum hashes
// are not dropped before the real code lands. Delete the matching import here
// once a non-tagged file imports the module.
package tools

import (
	_ "github.com/getsentry/sentry-go"
	_ "github.com/gowebpki/jcs"
	_ "github.com/rabbitmq/amqp091-go"
	_ "github.com/redis/go-redis/v9"
	_ "github.com/sony/gobreaker/v2"
	_ "github.com/testcontainers/testcontainers-go"
	_ "github.com/testcontainers/testcontainers-go/modules/postgres"
	_ "github.com/testcontainers/testcontainers-go/modules/rabbitmq"
	_ "github.com/testcontainers/testcontainers-go/modules/redis"
)
