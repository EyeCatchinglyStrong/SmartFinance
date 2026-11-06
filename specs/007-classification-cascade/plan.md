# Implementation Plan: Hybrid Classification Cascade, Review Queue & NL Search Backend

**Branch**: `007-classification-cascade` (`sprint1/feat/ai-cascade` [ai], `sprint1/feat/core-classify` [back], `sprint1/feat/app-review-queue` [front]) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

- **Device**: L0–L2 cascade behind 006's port, a pending queue synced via sync/async endpoints, prediction application rules, corrections → rules, dictionary deltas, S03 review queue, M01 picker.
- **core**: classify proxy (scrub, quota, idempotency, 3 s deadline, circuit breaker), jobs via outbox → RabbitMQ, the core-worker relay and consumers, feedback, dictionary proxy, and NL-search proxy.
- **AI**: gRPC servicers, PII gate, cache → dictionary → multilingual-e5-small/pgvector retrieval → RAG LLM with calibration, singleflight, budget, ai-worker (jobs, votes with k-anonymous promotion, user deletion), seed merchants, eval harness and CI gate, NL search interpreter.

Contracts are sealed: 4 proto files and 5 REST paths. Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Python 3.12, Go 1.24, Dart/Flutter

**Primary Dependencies**: grpcio(aio), sentence-transformers + torch CPU, psycopg3 + pgvector, openai SDK, aio-pika, redis-py, scikit-learn (offline calibration only), structlog; Go grpc, sony/gobreaker, amqp091-go, singleflight; Flutter kit (004), workmanager

**Storage**: ai schema (dictionary_entries, merchant_embeddings with HNSW, votes, classification_log, outbox (to add); cache in Redis), core outbox/processed, Redis, device tables

**Testing**: pytest (+ hypothesis for the PII gate), eval harness, Go unit/integration (testcontainers Postgres/Redis/RabbitMQ), contract tests (openapi + proto via bufconn), Flutter unit/widget/golden, patrol

**Target Platform**: Linux containers; Android 26+

**Performance Goals**: classify p95 ≤ 300 ms non-LLM / ≤ 3 s LLM; 300-item job < 2 min; S03 60 fps swipes

**Constraints**: INV-1/2 (scrubbed text only, triple gate), INV-4 (only core calls AI), INV-5, INV-6 (provenance on every prediction), INV-7 (amount bucket only), rubric #47/#59/#60/#61/#52

**Scale/Scope**: 3 gRPC services, 5 REST paths, 2 screens, 500 seed merchants, ≥ 300 + 30 golden items

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I tags | PASS | `[ai]` service/evals/prompts; `[back]` proxy/worker; `[front]` cascade/S03/M01; `[devops]` compose services/CI eval/model cache; `[design]` consent toggle variant |
| Art. II §2 contracts | PASS | proto (buf lint OK) + openapi (validator OK) sealed before tasks |
| Art. VII design | PASS w/ gate | S03/M01 approved; consent toggle copy pending (debug-only until approved) |
| INV-1/2/4/6/7 | PASS | scrubbed text, amount bucket, provenance fields, AI only via core |
| Art. VI TDD + mocks only external | PASS | LLM via fake provider/httptest; real Postgres/Redis/RabbitMQ in integration |

## Project Structure

```text
proto/smartfinance/ai/v1/{classifier,knowledge,types}.proto (AI service PRs #3+)  specs/007-classification-cascade/contracts/events.proto.draft (moves to proto/smartfinance/events/v1/ when the AI protos merge)
catalog/taxonomy/synonyms.fa.yaml
services/ai/src/smartfinance_ai/
├── servicers/{classifier.py,knowledge.py,search.py}
├── cascade/{pipeline.py,cache.py,dictionary.py,retrieval.py,llm_stage.py,calibration.py,singleflight.py}
├── gateway/{base.py,openai_compat.py,fake.py,budget.py}
├── privacy/pii_gate.py
├── embeddings/bge_m3.py
├── search/{interpreter.py,jalali_ranges.py,money_phrases.py}
├── worker/{main.py,jobs_consumer.py,feedback_consumer.py,user_deleted_consumer.py,outbox_relay.py,promotion.py}
├── seed/{__main__.py,merchants_v1.yaml}
├── prompts/{classify.v1.toml,search.v1.toml}
├── calibration/v1.json
└── evals/{runner.py,metrics.py,data/golden_v1.jsonl,data/search_golden_v1.jsonl,baseline.json}
services/core/internal/
├── usecase/classify/{classify.go,jobs.go,feedback.go,dictionary.go,search.go}
├── infrastructure/{grpc/ai_client.go,breaker.go, rabbitmq/{topology.go,publisher.go,consumer.go}, outbox/relay.go, scrub/scrubber.go}
├── infrastructure/rabbitmq/consumers/{classify_results.go,dictionary_updated.go}
└── presentation/controllers/v1/{classify_controller.go,feedback_controller.go,search_controller.go}
apps/mobile/lib/
├── classification/{cascade_classifier.dart,classification_sync.dart,prediction_applier.dart,dictionary_sync.dart,corrections.dart}
├── features/review/{review_queue_page.dart,review_controller.dart}
└── features/category_picker/{category_picker_sheet.dart,category_search.dart}
```

## Implementation Phases

1. Contracts → codegen; synonyms; seed merchants list; golden sets (data first).
2. AI: gate → embeddings → cascade stages → calibration → servicers → evals + CI gate.
3. core: scrubber parity → AI client + breaker → `/v1/classify` → outbox relay + RabbitMQ topology → jobs → feedback → dictionary → search.
4. AI worker: jobs, feedback promotion, user deletion.
5. Device: cascade + sync + applier + corrections + dictionary sync → M01 → S03.
6. NL search interpreter + golden eval.
7. Devops: Compose `ai-worker`, model cache volume, nightly real-LLM eval.

## Risks

| Risk | Mitigation |
|---|---|
| multilingual-e5-small CPU latency/memory (~2.3 GB RAM) | Resource limits; batch; int8 ONNX later (perf feature) |
| LLM provider access from Iran / sanctions | Provider-agnostic gateway; self-hosted OpenAI-compatible option; fake keeps CI green |
| Calibration overfits small golden set | Report CIs; re-fit as labeled data grows; t_auto configurable |
| RabbitMQ complexity for a small team | Shared topology code, integration tests with testcontainers RabbitMQ, DLQ alerts documented |

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| Async jobs via outbox + RabbitMQ | Backfill bursts + rubric #47; architecture §7.3 | Sync batches only: holds connections, no cost control, loses rubric points |
| Separate ai-worker process | Consumers shouldn't share the gRPC serving process's latency budget | Single process: model memory contention with request serving |
