//go:build integration

package integration

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/testcontainers/testcontainers-go"
	tcrabbit "github.com/testcontainers/testcontainers-go/modules/rabbitmq"
	"github.com/testcontainers/testcontainers-go/wait"

	infraClassify "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq/consumers"
	infraRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/redis"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

func asyncRabbitURL(t *testing.T) string {
	t.Helper()
	if url := strings.TrimSpace(os.Getenv("RABBITMQ_URL")); url != "" {
		return url
	}
	testcontainers.SkipIfProviderIsNotHealthy(t)
	ctx := context.Background()
	ctr, err := tcrabbit.Run(ctx, rabbitMQImageFromVersionsEnv())
	testcontainers.CleanupContainer(t, ctr)
	if err != nil {
		t.Fatalf("start rabbitmq: %v", err)
	}
	url, err := ctr.AmqpURL(ctx)
	if err != nil {
		t.Fatalf("amqp url: %v", err)
	}
	return url
}

func asyncRedisURL(t *testing.T) string {
	t.Helper()
	if url := strings.TrimSpace(os.Getenv("REDIS_URL")); url != "" {
		return url
	}
	testcontainers.SkipIfProviderIsNotHealthy(t)
	ctx := context.Background()
	ctr, err := testcontainers.GenericContainer(ctx, testcontainers.GenericContainerRequest{
		ContainerRequest: testcontainers.ContainerRequest{
			Image:        "redis:7-alpine",
			ExposedPorts: []string{"6379/tcp"},
			WaitingFor:   wait.ForListeningPort("6379/tcp"),
		},
		Started: true,
	})
	testcontainers.CleanupContainer(t, ctr)
	if err != nil {
		t.Fatalf("start redis: %v", err)
	}
	endpoint, err := ctr.PortEndpoint(ctx, "6379/tcp", "redis")
	if err != nil {
		t.Fatalf("redis endpoint: %v", err)
	}
	return endpoint
}

// consume runs a consumer until the returned stop function is called.
func consume(t *testing.T, url, queue string, h rabbitmq.Handler) (stop func()) {
	t.Helper()
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { defer close(done); _ = rabbitmq.NewConsumer(url, queue, h, nil).Run(ctx) }()
	stop = func() {
		cancel()
		select {
		case <-done:
		case <-time.After(15 * time.Second):
			t.Error("consumer did not stop")
		}
	}
	t.Cleanup(stop)
	return stop
}

// TestClassifyAsyncJobEndToEnd follows one job through core-api, the outbox,
// RabbitMQ, a stub AI consumer and core-worker's handler (007 T023, FR-021,
// FR-022, SC-006). core-worker is down while the result is published, so the
// result has to survive in the queue, and a redelivered result must not change
// or duplicate anything.
//
// It lives in this package, not tests/integration/classify, because its outbox
// relay would otherwise run in parallel with the relay tests here and publish
// their rows.
func TestClassifyAsyncJobEndToEnd(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("CORE_DATABASE_URL not set")
	}
	rabbitURL := asyncRabbitURL(t)
	redisClient, err := infraRedis.NewClient(asyncRedisURL(t))
	if err != nil {
		t.Fatalf("redis: %v", err)
	}
	db, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	if sqlDB, err := db.DB(); err == nil {
		t.Cleanup(func() { _ = sqlDB.Close() })
	}

	ctx := context.Background()
	uow := persistence.NewUnitOfWork(db)
	taxonomy := infraClassify.NewTaxonomyAdapter(uow)
	version, err := taxonomy.LatestVersion(ctx)
	if err != nil {
		t.Fatalf("taxonomy version: %v", err)
	}
	newJobs := func() *classify.Jobs {
		return classify.NewJobs(uow, infraClassify.NewRedisJobStore(redisClient.Raw()),
			infraClassify.NewPIIScrubber(), infraClassify.NewMemoryIdempotencyStore(), taxonomy, nil)
	}

	// core-api
	gin.SetMode(gin.TestMode)
	deviceID := uuidv7.New().String()
	ctrl := v1.NewClassifyJobsController(newJobs())
	router := gin.New()
	router.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	router.Use(func(c *gin.Context) { c.Set("device_id", deviceID) })
	router.POST("/v1/classify/jobs", ctrl.Create)
	router.GET("/v1/classify/jobs/:job_id", ctrl.Get)

	call := func(method, path, body string) (int, classify.JobStatus) {
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Idempotency-Key", uuidv7.New().String())
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
		var st classify.JobStatus
		_ = json.Unmarshal(w.Body.Bytes(), &st)
		return w.Code, st
	}

	// Stub AI consumer: answers each requested job with one prediction per item,
	// following the protojson contract.
	publisher := rabbitmq.NewPublisher(rabbitURL)
	t.Cleanup(func() { _ = publisher.Close() })
	replies := make(chan outbox.Message, 8)
	requested := make(chan string, 8)
	consume(t, rabbitURL, "ai.classify.jobs", func(ctx context.Context, d rabbitmq.Delivery) error {
		var env outbox.Envelope
		if err := json.Unmarshal(d.Body, &env); err != nil {
			return err
		}
		var job struct {
			JobID string `json:"jobId"`
			Items []struct {
				ItemID string `json:"itemId"`
			} `json:"items"`
		}
		if err := json.Unmarshal(env.Data, &job); err != nil {
			return err
		}
		preds := []map[string]any{}
		for _, it := range job.Items {
			preds = append(preds, map[string]any{
				"itemId": it.ItemID, "categoryId": "food.cafe", "confidence": 0.9, "level": "LEVEL_EMBEDDING",
			})
		}
		data, err := json.Marshal(map[string]any{"jobId": job.JobID, "predictions": preds})
		if err != nil {
			return err
		}
		id := uuidv7.New().String()
		body, err := json.Marshal(outbox.Envelope{
			SpecVersion: "1.0", ID: id, Source: "stub-ai", Type: classify.JobCompletedRoutingKey,
			Time: time.Now().UTC().Format(time.RFC3339), DataContentType: "application/json", Data: data,
		})
		if err != nil {
			return err
		}
		reply := outbox.Message{
			Exchange: rabbitmq.Exchange, RoutingKey: classify.JobCompletedRoutingKey,
			MessageID: id, ContentType: "application/cloudevents+json", Body: body,
		}
		if err := publisher.Publish(ctx, reply); err != nil {
			return err
		}
		replies <- reply
		requested <- string(env.Data)
		return nil
	})

	// Declare the topology and then take core-worker down, so the result waits.
	startWorker := func() func() {
		return consume(t, rabbitURL, consumers.ClassifyResultsQueue, consumers.ClassifyResults(newJobs()))
	}
	stopWorker := startWorker()
	time.Sleep(time.Second)
	stopWorker()

	relayCtx, stopRelay := context.WithCancel(ctx)
	relayDone := make(chan struct{})
	relay := outbox.NewRelay(uow, publisher, outbox.Config{PollInterval: 100 * time.Millisecond}, nil)
	go func() { defer close(relayDone); _ = relay.Run(relayCtx) }()
	t.Cleanup(func() { stopRelay(); <-relayDone })

	code, created := call(http.MethodPost, "/v1/classify/jobs", `{"taxonomy_version":`+
		strconv.Itoa(version)+
		`,"items":[{"item_id":"a","merchant_text":"SYNTHETIC CAFE","merchant_key":"synthetic cafe","direction":"debit","amount_bucket":3,"bank_id":"synthetic","txn_type":"purchase","locale":"fa"}]}`)
	if code != http.StatusAccepted || created.JobID == "" {
		t.Fatalf("POST = %d %+v", code, created)
	}

	var reply outbox.Message
	deadline := time.After(30 * time.Second)
	for found := false; !found; {
		select {
		case reply = <-replies:
			data := <-requested
			if !strings.Contains(data, created.JobID) {
				continue // a job left over from an earlier run
			}
			found = true
			if strings.Contains(data, deviceID) {
				t.Error("requested event carries the device id (INV-2)")
			}
		case <-deadline:
			t.Fatal("the stub AI never received the job")
		}
	}

	path := "/v1/classify/jobs/" + created.JobID
	if code, st := call(http.MethodGet, path, ""); code != http.StatusOK || st.Status != classify.JobQueued {
		t.Fatalf("while core-worker is down: %d %+v", code, st)
	}

	startWorker()
	waitDone := func() classify.JobStatus {
		for end := time.Now().Add(30 * time.Second); time.Now().Before(end); time.Sleep(100 * time.Millisecond) {
			if _, st := call(http.MethodGet, path, ""); st.Status == classify.JobDone {
				return st
			}
		}
		t.Fatal("job never finished")
		return classify.JobStatus{}
	}
	first := waitDone()
	if len(first.Predictions) != 1 || first.Predictions[0].ItemID != "a" {
		t.Fatalf("predictions = %+v", first.Predictions)
	}

	// Redeliver the same result.
	if err := publisher.Publish(ctx, reply); err != nil {
		t.Fatalf("redeliver: %v", err)
	}
	time.Sleep(time.Second)
	if again := waitDone(); len(again.Predictions) != 1 {
		t.Errorf("redelivery changed the result: %+v", again.Predictions)
	}
	var processed int64
	if err := db.Raw(`SELECT count(*) FROM core.processed_events WHERE event_id = ? AND consumer = ?`,
		reply.MessageID, classify.ResultsConsumer).Scan(&processed).Error; err != nil {
		t.Fatalf("count processed: %v", err)
	}
	if processed != 1 {
		t.Errorf("processed_events rows = %d, want 1", processed)
	}
}
