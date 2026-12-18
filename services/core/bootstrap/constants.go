package bootstrap

import "time"

const (
	EnvLocal      = "local"
	EnvCI         = "ci"
	EnvStaging    = "staging"
	EnvProduction = "production"

	DefaultHTTPAddr   = ":8080"
	DefaultAIGRPCAddr = "localhost:50051"
	DefaultLogLevel   = "INFO"

	// DefaultClassifyTimeout bounds one ClassifierService.Classify call. It must stay
	// above the AI service's per-level timeout (6 s) or LLM failover cannot finish (TD-008).
	DefaultClassifyTimeout = 8 * time.Second
)
