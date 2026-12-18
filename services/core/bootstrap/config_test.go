package bootstrap_test

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

func TestLoadConfig_Defaults(t *testing.T) {
	os.Unsetenv("APP_ENV")
	os.Unsetenv("HTTP_ADDR")
	os.Unsetenv("CORE_DATABASE_URL")
	os.Unsetenv("AI_GRPC_ADDR")
	os.Unsetenv("SENTRY_DSN")
	os.Unsetenv("LOG_LEVEL")

	cfg, err := bootstrap.LoadConfig()
	if err != nil {
		t.Fatalf("unexpected error loading default config: %v", err)
	}

	if cfg.AppEnv != bootstrap.EnvLocal {
		t.Errorf("expected AppEnv %s, got %s", bootstrap.EnvLocal, cfg.AppEnv)
	}
	if cfg.HTTPAddr != bootstrap.DefaultHTTPAddr {
		t.Errorf("expected HTTPAddr %s, got %s", bootstrap.DefaultHTTPAddr, cfg.HTTPAddr)
	}
	if cfg.AIGRPCAddr != bootstrap.DefaultAIGRPCAddr {
		t.Errorf("expected AIGRPCAddr %s, got %s", bootstrap.DefaultAIGRPCAddr, cfg.AIGRPCAddr)
	}
	if cfg.LogLevel != bootstrap.DefaultLogLevel {
		t.Errorf("expected LogLevel %s, got %s", bootstrap.DefaultLogLevel, cfg.LogLevel)
	}

	logger := bootstrap.InitLogger("test-service", cfg)
	if logger == nil {
		t.Fatal("expected logger to not be nil")
	}
}

func TestLoadConfig_ValidationErrors(t *testing.T) {
	os.Setenv("APP_ENV", "invalid_env")
	defer os.Unsetenv("APP_ENV")

	if _, err := bootstrap.LoadConfig(); err == nil {
		t.Errorf("expected error for invalid APP_ENV, got nil")
	}

	os.Setenv("APP_ENV", "production")
	os.Setenv("LOG_LEVEL", "INVALID_LOG_LEVEL")
	defer os.Unsetenv("LOG_LEVEL")

	if _, err := bootstrap.LoadConfig(); err == nil {
		t.Errorf("expected error for invalid LOG_LEVEL, got nil")
	}
}

func TestLoadConfig_OTPProviderAndFerz(t *testing.T) {
	t.Run("defaults to fake and ferzz base url", func(t *testing.T) {
		t.Setenv("APP_ENV", "local")
		t.Setenv("OTP_PROVIDER", "")
		t.Setenv("FERZ_BASE_URL", "")
		t.Setenv("FERZ_TOKEN", "")
		t.Setenv("FERZ_TOKEN_FILE", "")
		t.Setenv("FERZ_TIMEOUT", "")

		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.OTPProvider != "fake" {
			t.Fatalf("OTPProvider = %q, want fake", cfg.OTPProvider)
		}
		if cfg.FerzBaseURL != "https://gateway.ferzz.ir" {
			t.Fatalf("FerzBaseURL = %q, want https://gateway.ferzz.ir", cfg.FerzBaseURL)
		}
		if cfg.FerzTimeout != 3*time.Second {
			t.Fatalf("FerzTimeout = %v, want 3s", cfg.FerzTimeout)
		}
	})

	t.Run("loads token from FERZ_TOKEN_FILE", func(t *testing.T) {
		secrets := setProductionSecrets(t)
		t.Setenv("APP_ENV", "production")
		t.Setenv("OTP_PROVIDER", "ferz")
		t.Setenv("FERZ_TOKEN", "")
		t.Setenv("FERZ_TOKEN_FILE", secrets["ferz_token"])

		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.FerzToken != "file-secret-token" {
			t.Fatalf("FerzToken = %q, want file-secret-token", cfg.FerzToken)
		}
	})

	t.Run("production refuses fake OTP_PROVIDER", func(t *testing.T) {
		t.Setenv("APP_ENV", "production")
		t.Setenv("OTP_PROVIDER", "fake")

		if _, err := bootstrap.LoadConfig(); err == nil {
			t.Fatal("expected error when APP_ENV=production and OTP_PROVIDER=fake")
		}
	})

	t.Run("rejects unknown OTP_PROVIDER", func(t *testing.T) {
		t.Setenv("APP_ENV", "local")
		t.Setenv("OTP_PROVIDER", "invalid-provider")

		if _, err := bootstrap.LoadConfig(); err == nil {
			t.Fatal("expected error for invalid OTP_PROVIDER")
		}
	})

	t.Run("loads REDIS_URL, OTP_HMAC_KEY_FILE, and PHONE_PEPPER_FILE", func(t *testing.T) {
		dir := t.TempDir()
		hmacFile := filepath.Join(dir, "otp_hmac_key")
		pepperFile := filepath.Join(dir, "phone_pepper")
		if err := os.WriteFile(hmacFile, []byte("hmac-secret-value\n"), 0o600); err != nil {
			t.Fatalf("write hmac file: %v", err)
		}
		if err := os.WriteFile(pepperFile, []byte("pepper-secret-value\n"), 0o600); err != nil {
			t.Fatalf("write pepper file: %v", err)
		}
		t.Setenv("APP_ENV", "local")
		t.Setenv("REDIS_URL", "redis://redis:6379/0")
		t.Setenv("OTP_HMAC_KEY", "")
		t.Setenv("OTP_HMAC_KEY_FILE", hmacFile)
		t.Setenv("PHONE_PEPPER", "")
		t.Setenv("PHONE_PEPPER_FILE", pepperFile)

		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.RedisURL != "redis://redis:6379/0" {
			t.Fatalf("RedisURL = %q, want redis://redis:6379/0", cfg.RedisURL)
		}
		if cfg.OTPHMACKey != "hmac-secret-value" {
			t.Fatalf("OTPHMACKey = %q, want hmac-secret-value", cfg.OTPHMACKey)
		}
		if cfg.PhonePepper != "pepper-secret-value" {
			t.Fatalf("PhonePepper = %q, want pepper-secret-value", cfg.PhonePepper)
		}
	})
}

func TestLoadConfig_ClassifyTimeout(t *testing.T) {
	t.Run("defaults to 8s", func(t *testing.T) {
		t.Setenv("APP_ENV", "local")
		t.Setenv("CLASSIFY_TIMEOUT", "")
		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.ClassifyTimeout != 8*time.Second {
			t.Fatalf("ClassifyTimeout = %v, want 8s", cfg.ClassifyTimeout)
		}
	})
	t.Run("reads CLASSIFY_TIMEOUT", func(t *testing.T) {
		t.Setenv("APP_ENV", "local")
		t.Setenv("CLASSIFY_TIMEOUT", "5s")
		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.ClassifyTimeout != 5*time.Second {
			t.Fatalf("ClassifyTimeout = %v, want 5s", cfg.ClassifyTimeout)
		}
	})
	for _, bad := range []string{"abc", "0s", "-1s"} {
		t.Run("rejects "+bad, func(t *testing.T) {
			t.Setenv("APP_ENV", "local")
			t.Setenv("CLASSIFY_TIMEOUT", bad)
			if _, err := bootstrap.LoadConfig(); err == nil {
				t.Fatalf("LoadConfig accepted CLASSIFY_TIMEOUT=%q", bad)
			}
		})
	}
}
