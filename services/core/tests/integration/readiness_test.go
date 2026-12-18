//go:build integration

package integration

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
)

type degradedAIPinger struct{}

func (d *degradedAIPinger) Ping(ctx context.Context) error {
	return context.DeadlineExceeded
}

func TestReadinessIntegration_DBUp_AIDown_Returns200Degraded(t *testing.T) {
	dbURL := os.Getenv("CORE_DATABASE_URL")
	if dbURL == "" {
		t.Skip("skipping integration test: CORE_DATABASE_URL not set")
	}

	db, err := gorm.Open(postgres.Open(dbURL), &gorm.Config{})
	if err != nil {
		t.Fatalf("failed to connect to DB: %v", err)
	}
	sqlDB, err := db.DB()
	if err != nil {
		t.Fatalf("failed to get sql.DB: %v", err)
	}
	defer sqlDB.Close()

	checker := health.NewChecker(sqlDB, &degradedAIPinger{}, nil)
	sysCtrl := controllers.NewSystemController(checker)
	router := routes.SetupRouter(routes.RouterConfig{
		Env:        "local",
		SystemCtrl: sysCtrl,
	})

	for _, path := range []string{"/ready", "/readyz", "/health"} {
		req, _ := http.NewRequest(http.MethodGet, path, nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Errorf("[%s] expected 200 degraded, got %d", path, w.Code)
		}

		var body map[string]interface{}
		if err := json.Unmarshal(w.Body.Bytes(), &body); err != nil {
			t.Fatalf("[%s] failed to parse response JSON: %v", path, err)
		}
		if body["status"] != "degraded" {
			t.Errorf("[%s] expected status degraded, got %v", path, body["status"])
		}

		bodyStr := w.Body.String()
		if strings.Contains(bodyStr, "localhost") || strings.Contains(bodyStr, "5432") {
			t.Errorf("[%s] body leaked sensitive host/port info: %s", path, bodyStr)
		}
	}
}
