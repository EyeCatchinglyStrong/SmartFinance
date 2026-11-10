//go:build wireinject
// +build wireinject

package wire

import (
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	"github.com/google/wire"
)

// InitializeWorker initializes the worker application graph (no Gin, no HTTP).
func InitializeWorker(cfg *bootstrap.Config) (*ApplicationWorker, error) {
	wire.Build(
		CoreSet,
		wire.Struct(new(ApplicationWorker), "*"),
	)
	return nil, nil
}
