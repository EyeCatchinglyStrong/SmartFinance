//go:build wireinject
// +build wireinject

package wire

import (
	"github.com/google/wire"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

// InitializeAPI initializes the API application graph.
func InitializeAPI(cfg *bootstrap.Config) (*ApplicationAPI, error) {
	wire.Build(
		CoreSet,
		ExamplesSet,
		PresentationSet,
		wire.Struct(new(ApplicationAPI), "*"),
	)
	return nil, nil
}
