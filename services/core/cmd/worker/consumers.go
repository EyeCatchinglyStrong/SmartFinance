package main

import (
	"context"
	"log/slog"

	"gorm.io/gorm"

	infraCache "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache"
	infraClassify "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	repo "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq/consumers"
	infraRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/redis"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
	classifyUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/classify"
)

// queueHandler is one queue core-worker reads.
type queueHandler struct {
	queue   string
	handler rabbitmq.Handler
}

// workerConsumers builds the handlers core-worker can run with what it has.
// Job results and dictionary invalidation need Redis, which they share with
// core-api; without it those queues are left alone so their messages wait.
func workerConsumers(db *gorm.DB, redisClient *infraRedis.Client, log *slog.Logger) []queueHandler {
	if db == nil {
		return nil
	}
	proposals := admin.NewProposalService(
		repo.NewAdminRepository(db),
		repo.NewProcessedEventRepository(db),
		nil, // handling an event never calls the AI service
		repo.NewAuditLogRepository(db),
		nil,
	)
	out := []queueHandler{{
		consumers.TemplateProposedQueue,
		consumers.TemplateProposed(NewTemplateProposedConsumer(proposals)),
	}}
	if redisClient == nil {
		return out
	}

	uow := persistence.NewUnitOfWork(db)
	taxonomy := infraClassify.NewTaxonomyAdapter(uow)
	jobs := classifyUseCase.NewJobs(
		uow,
		infraClassify.NewRedisJobStore(redisClient.Raw()),
		infraClassify.NewPIIScrubber(),
		infraClassify.NewMemoryIdempotencyStore(), // unused when applying results
		taxonomy,
		log,
	)
	dictionary := classifyUseCase.NewDictionary(nil, infraCache.NewRedisKVStore(redisClient.Raw()), taxonomy, log)
	return append(out,
		queueHandler{consumers.ClassifyResultsQueue, consumers.ClassifyResults(jobs)},
		queueHandler{consumers.DictionaryUpdatedQueue, consumers.DictionaryUpdated(dictionary)},
	)
}

// runConsumer reads one queue until ctx ends.
func runConsumer(ctx context.Context, url string, q queueHandler, log *slog.Logger) {
	if err := rabbitmq.NewConsumer(url, q.queue, q.handler, log).Run(ctx); err != nil {
		log.Error("consumer stopped", "queue", q.queue, "error", err)
	}
}
