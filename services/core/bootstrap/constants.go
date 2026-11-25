package bootstrap

const (
	EnvLocal      = "local"
	EnvCI         = "ci"
	EnvStaging    = "staging"
	EnvProduction = "production"

	DefaultHTTPAddr   = ":8080"
	DefaultAIGRPCAddr = "localhost:50051"
	DefaultLogLevel   = "INFO"
)
