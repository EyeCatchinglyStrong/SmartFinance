package main

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/observability"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
)

// relayConfig is the outbox relay configuration with its metrics hooked up:
// after every poll the relay reports the age of its oldest pending event,
// which becomes outbox_lag_seconds (007 FR-026). Without a registry the relay
// runs with its defaults.
func relayConfig(reg *observability.Registry) outbox.Config {
	if reg == nil {
		return outbox.Config{}
	}
	return outbox.Config{OnLag: func(lag time.Duration) { reg.SetOutboxLag(lag.Seconds()) }}
}
