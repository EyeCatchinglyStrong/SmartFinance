package bootstrap_test

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

// setProductionSecrets writes every required production secret to temp files
// and points the *_FILE env vars at them. It returns the file paths by key.
func setProductionSecrets(t *testing.T) map[string]string {
	t.Helper()
	dir := t.TempDir()
	paths := map[string]string{
		"jwt":           filepath.Join(dir, "jwt_signing_key"),
		"otp_hmac":      filepath.Join(dir, "otp_hmac_key"),
		"pepper":        filepath.Join(dir, "phone_pepper"),
		"ferz_token":    filepath.Join(dir, "ferz_token"),
		"kek":           filepath.Join(dir, "kek"),
		"altcha_hmac":   filepath.Join(dir, "altcha_hmac_key"),
		"feedback_hmac": filepath.Join(dir, "feedback_hmac_key"),
	}
	for key, path := range paths {
		content := "file-secret-token\n"
		if key == "ferz_token" {
			content = "file-secret-token\n"
		}
		if err := os.WriteFile(path, []byte(content), 0o600); err != nil {
			t.Fatalf("write %s secret: %v", key, err)
		}
	}

	t.Setenv("APP_ENV", "production")
	t.Setenv("OTP_PROVIDER", "ferz")
	t.Setenv("JWT_SIGNING_KEY_FILE", paths["jwt"])
	t.Setenv("OTP_HMAC_KEY", "")
	t.Setenv("OTP_HMAC_KEY_FILE", paths["otp_hmac"])
	t.Setenv("PHONE_PEPPER", "")
	t.Setenv("PHONE_PEPPER_FILE", paths["pepper"])
	t.Setenv("FERZ_TOKEN", "")
	t.Setenv("FERZ_TOKEN_FILE", paths["ferz_token"])
	t.Setenv("KEK", "")
	t.Setenv("KEK_FILE", paths["kek"])
	t.Setenv("KEK_ID", "kek-v1")
	t.Setenv("ALTCHA_HMAC_KEY", "")
	t.Setenv("ALTCHA_HMAC_KEY_FILE", paths["altcha_hmac"])
	t.Setenv("FEEDBACK_HMAC_KEY", "")
	t.Setenv("FEEDBACK_HMAC_KEY_FILE", paths["feedback_hmac"])
	t.Setenv("REDIS_URL", "redis://redis:6379/0")
	return paths
}

func TestLoadConfig_ProductionRequiresSecrets(t *testing.T) {
	t.Run("loads when every required secret is present", func(t *testing.T) {
		setProductionSecrets(t)

		cfg, err := bootstrap.LoadConfig()
		if err != nil {
			t.Fatalf("LoadConfig: %v", err)
		}
		if cfg.KEK != "file-secret-token" {
			t.Fatalf("KEK = %q, want file-secret-token", cfg.KEK)
		}
		if cfg.ALTCHAHMACKey != "file-secret-token" {
			t.Fatalf("ALTCHAHMACKey = %q, want file-secret-token", cfg.ALTCHAHMACKey)
		}
		if cfg.RedisURL != "redis://redis:6379/0" {
			t.Fatalf("RedisURL = %q, want redis://redis:6379/0", cfg.RedisURL)
		}
	})

	missing := []struct {
		name string
		keys []string
	}{
		{name: "JWT_SIGNING_KEY_FILE", keys: []string{"JWT_SIGNING_KEY_FILE"}},
		{name: "OTP_HMAC_KEY", keys: []string{"OTP_HMAC_KEY", "OTP_HMAC_KEY_FILE"}},
		{name: "PHONE_PEPPER", keys: []string{"PHONE_PEPPER", "PHONE_PEPPER_FILE"}},
		{name: "FERZ_TOKEN", keys: []string{"FERZ_TOKEN", "FERZ_TOKEN_FILE"}},
		{name: "KEK", keys: []string{"KEK", "KEK_FILE"}},
		{name: "KEK_ID", keys: []string{"KEK_ID"}},
		{name: "ALTCHA_HMAC_KEY", keys: []string{"ALTCHA_HMAC_KEY", "ALTCHA_HMAC_KEY_FILE"}},
		{name: "FEEDBACK_HMAC_KEY", keys: []string{"FEEDBACK_HMAC_KEY", "FEEDBACK_HMAC_KEY_FILE"}},
		{name: "REDIS_URL", keys: []string{"REDIS_URL"}},
	}
	for _, tc := range missing {
		t.Run("refuses production when "+tc.name+" is missing", func(t *testing.T) {
			setProductionSecrets(t)
			for _, key := range tc.keys {
				t.Setenv(key, "")
			}

			if _, err := bootstrap.LoadConfig(); err == nil {
				t.Fatalf("expected error when %s is missing in production", tc.name)
			}
		})
	}
}
