package bootstrap

import (
	"fmt"
	"os"
	"strings"
	"time"
)

// Config represents runtime configuration loaded from environment variables per contracts §3.
type Config struct {
	AppEnv                 string
	HTTPAddr               string
	CoreDatabaseURL        string
	CoreMigrateDatabaseURL string
	AIGRPCAddr             string
	// ClassifyTimeout is the deadline for one AI classify call (CLASSIFY_TIMEOUT, default 8s).
	ClassifyTimeout time.Duration
	SentryDSN       string
	// RabbitMQURL is the AMQP URL (amqp://user:pass@host:5672/). Empty disables
	// the outbox relay and the consumers in core-worker.
	RabbitMQURL        string
	LogLevel           string
	NobitexBaseURL     string
	EtherscanAPIKey    string
	TronGridAPIKey     string
	CoinGeckoAPIKey    string
	MetricsAddr        string
	PprofEnabled       bool
	DemoCryptoFallback bool
	FeedbackHMACKey    string
	JWTSigningKeyFile  string
	DemoSmokeToken     string
	OTPProvider        string
	FerzBaseURL        string
	FerzToken          string
	FerzTokenFile      string
	FerzTimeout        time.Duration
	RedisURL           string
	OTPHMACKey         string
	PhonePepper        string
	KEKID              string
	KEKFile            string
	KEK                string
	ALTCHAHMACKey      string
	ALTCHAHMACKeyFile  string
}

// LoadConfig reads and validates configuration from environment variables.
func LoadConfig() (*Config, error) {
	appEnv := strings.ToLower(strings.TrimSpace(getEnvOrDefault("APP_ENV", EnvLocal)))
	switch appEnv {
	case EnvLocal, EnvCI, EnvStaging, EnvProduction:
	default:
		return nil, fmt.Errorf("invalid APP_ENV %q: must be one of local, ci, staging, production", appEnv)
	}

	httpAddr := getEnvOrDefault("HTTP_ADDR", DefaultHTTPAddr)
	aiGRPCAddr := getEnvOrDefault("AI_GRPC_ADDR", DefaultAIGRPCAddr)
	logLevel := strings.ToUpper(strings.TrimSpace(getEnvOrDefault("LOG_LEVEL", DefaultLogLevel)))

	switch logLevel {
	case "DEBUG", "INFO", "WARN", "ERROR":
	default:
		return nil, fmt.Errorf("invalid LOG_LEVEL %q: must be one of DEBUG, INFO, WARN, ERROR", logLevel)
	}

	otpProvider := strings.ToLower(strings.TrimSpace(getEnvOrDefault("OTP_PROVIDER", "fake")))
	switch otpProvider {
	case "fake", "ferz":
	default:
		return nil, fmt.Errorf("invalid OTP_PROVIDER %q: must be one of fake, ferz", otpProvider)
	}
	if appEnv == EnvProduction && otpProvider == "fake" {
		return nil, fmt.Errorf("OTP_PROVIDER=fake is forbidden when APP_ENV=production")
	}

	ferzToken, err := readEnvOrFile("FERZ_TOKEN", "FERZ_TOKEN_FILE")
	if err != nil {
		return nil, err
	}
	ferzTokenFile := strings.TrimSpace(os.Getenv("FERZ_TOKEN_FILE"))

	otpHMACKey, err := readEnvOrFile("OTP_HMAC_KEY", "OTP_HMAC_KEY_FILE")
	if err != nil {
		return nil, err
	}
	phonePepper, err := readEnvOrFile("PHONE_PEPPER", "PHONE_PEPPER_FILE")
	if err != nil {
		return nil, err
	}
	kek, err := readEnvOrFile("KEK", "KEK_FILE")
	if err != nil {
		return nil, err
	}
	altchaHMACKey, err := readEnvOrFile("ALTCHA_HMAC_KEY", "ALTCHA_HMAC_KEY_FILE")
	if err != nil {
		return nil, err
	}
	feedbackHMACKey, err := readEnvOrFile("FEEDBACK_HMAC_KEY", "FEEDBACK_HMAC_KEY_FILE")
	if err != nil {
		return nil, err
	}
	jwtSigningKeyFile := strings.TrimSpace(os.Getenv("JWT_SIGNING_KEY_FILE"))
	kekID := strings.TrimSpace(os.Getenv("KEK_ID"))
	kekFile := strings.TrimSpace(os.Getenv("KEK_FILE"))
	altchaHMACKeyFile := strings.TrimSpace(os.Getenv("ALTCHA_HMAC_KEY_FILE"))
	redisURL := strings.TrimSpace(os.Getenv("REDIS_URL"))

	if appEnv == EnvProduction {
		missing := make([]string, 0, 9)
		if jwtSigningKeyFile == "" {
			missing = append(missing, "JWT_SIGNING_KEY_FILE")
		}
		if otpHMACKey == "" {
			missing = append(missing, "OTP_HMAC_KEY/OTP_HMAC_KEY_FILE")
		}
		if phonePepper == "" {
			missing = append(missing, "PHONE_PEPPER/PHONE_PEPPER_FILE")
		}
		if ferzToken == "" {
			missing = append(missing, "FERZ_TOKEN/FERZ_TOKEN_FILE")
		}
		if kekID == "" {
			missing = append(missing, "KEK_ID")
		}
		if kek == "" {
			missing = append(missing, "KEK/KEK_FILE")
		}
		if altchaHMACKey == "" {
			missing = append(missing, "ALTCHA_HMAC_KEY/ALTCHA_HMAC_KEY_FILE")
		}
		if feedbackHMACKey == "" {
			missing = append(missing, "FEEDBACK_HMAC_KEY/FEEDBACK_HMAC_KEY_FILE")
		}
		if redisURL == "" {
			missing = append(missing, "REDIS_URL")
		}
		if len(missing) > 0 {
			return nil, fmt.Errorf("missing required secrets in production: %s", strings.Join(missing, ", "))
		}
	}

	ferzTimeout := 3 * time.Second
	if rawTimeout := strings.TrimSpace(os.Getenv("FERZ_TIMEOUT")); rawTimeout != "" {
		d, err := time.ParseDuration(rawTimeout)
		if err != nil || d <= 0 {
			return nil, fmt.Errorf("invalid FERZ_TIMEOUT %q: must be a positive duration", rawTimeout)
		}
		ferzTimeout = d
	}

	classifyTimeout := DefaultClassifyTimeout
	if rawTimeout := strings.TrimSpace(os.Getenv("CLASSIFY_TIMEOUT")); rawTimeout != "" {
		d, err := time.ParseDuration(rawTimeout)
		if err != nil || d <= 0 {
			return nil, fmt.Errorf("invalid CLASSIFY_TIMEOUT %q: must be a positive duration", rawTimeout)
		}
		classifyTimeout = d
	}

	cfg := &Config{
		AppEnv:                 appEnv,
		HTTPAddr:               httpAddr,
		CoreDatabaseURL:        os.Getenv("CORE_DATABASE_URL"),
		CoreMigrateDatabaseURL: os.Getenv("CORE_MIGRATE_DATABASE_URL"),
		AIGRPCAddr:             aiGRPCAddr,
		ClassifyTimeout:        classifyTimeout,
		SentryDSN:              os.Getenv("SENTRY_DSN"),
		RabbitMQURL:            strings.TrimSpace(os.Getenv("RABBITMQ_URL")),
		LogLevel:               logLevel,
		NobitexBaseURL:         strings.TrimSpace(os.Getenv("NOBITEX_BASE_URL")),
		EtherscanAPIKey:        strings.TrimSpace(os.Getenv("ETHERSCAN_API_KEY")),
		TronGridAPIKey:         strings.TrimSpace(os.Getenv("TRONGRID_API_KEY")),
		CoinGeckoAPIKey:        strings.TrimSpace(os.Getenv("COINGECKO_API_KEY")),
		MetricsAddr:            getEnvOrDefault("METRICS_ADDR", ":9090"),
		PprofEnabled:           strings.EqualFold(strings.TrimSpace(os.Getenv("PPROF_ENABLED")), "true"),
		DemoCryptoFallback:     strings.EqualFold(strings.TrimSpace(os.Getenv("DEMO_CRYPTO_FALLBACK")), "true"),
		FeedbackHMACKey:        feedbackHMACKey,
		JWTSigningKeyFile:      jwtSigningKeyFile,
		DemoSmokeToken:         strings.TrimSpace(os.Getenv("DEMO_SMOKE_TOKEN")),
		OTPProvider:            otpProvider,
		FerzBaseURL:            getEnvOrDefault("FERZ_BASE_URL", "https://gateway.ferzz.ir"),
		FerzToken:              ferzToken,
		FerzTokenFile:          ferzTokenFile,
		FerzTimeout:            ferzTimeout,
		RedisURL:               redisURL,
		OTPHMACKey:             otpHMACKey,
		PhonePepper:            phonePepper,
		KEKID:                  kekID,
		KEKFile:                kekFile,
		KEK:                    kek,
		ALTCHAHMACKey:          altchaHMACKey,
		ALTCHAHMACKeyFile:      altchaHMACKeyFile,
	}

	return cfg, nil
}

func readEnvOrFile(envKey, fileEnvKey string) (string, error) {
	if val := strings.TrimSpace(os.Getenv(envKey)); val != "" {
		return val, nil
	}
	filePath := strings.TrimSpace(os.Getenv(fileEnvKey))
	if filePath == "" {
		return "", nil
	}
	raw, err := os.ReadFile(filePath) //nolint:gosec // G703: secret file paths come from operator config, not user input
	if err != nil {
		return "", fmt.Errorf("read %s %q: %w", fileEnvKey, filePath, err)
	}
	return strings.TrimSpace(string(raw)), nil
}

func getEnvOrDefault(key, fallback string) string {
	if val := os.Getenv(key); strings.TrimSpace(val) != "" {
		return strings.TrimSpace(val)
	}
	return fallback
}
