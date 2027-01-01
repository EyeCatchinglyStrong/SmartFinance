# ADR-0007: gRPC for interactive calls, RabbitMQ for bulk, transactional outbox

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Backend, AI, DevOps leads
- **Supersedes / Superseded by:** —

## Context

There are two traffic shapes between core and AI:
- **Interactive.** A handful of items while the user is looking at the review sheet. Needs an answer in ~1–2 s.
- **Bulk or background.** Onboarding backfill (hundreds of items), feedback events, template samples. Latency-tolerant, but must not be lost, must respect cost caps, and must not hold connections open.

FS §7.2 lists both gRPC and RabbitMQ. We need clear rules for which to use and how to avoid dual-write inconsistencies.

## Decision

- **Interactive → gRPC unary** `ClassifierService.Classify`, deadline 3 s (8 s since TD-008, `CLASSIFY_TIMEOUT`), ≤ 50 items, with a circuit breaker in core.
- **Bulk, events → RabbitMQ** topic exchange `sf.events`:
  - CloudEvents envelope
  - at-least-once delivery, idempotent consumers (`processed_events` table)
  - TTL-based retry queues (10 s / 1 min / 10 min)
  - DLQ after 5 attempts
- **Transactional outbox** in every producer: the domain change and the outbox row commit in one Postgres transaction, and a relay (in `core-worker` / `ai-worker`) publishes and marks them sent.
- Trace context goes in AMQP headers.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. gRPC + RabbitMQ + outbox (chosen)** | Right tool per shape. No lost events. End-to-end tracing. | Two mechanisms to operate. Outbox relay adds a component. |
| B. gRPC only (streaming for bulk) | One mechanism | Backpressure and retry are on us. Long-lived streams through restarts. No durable queue during AI outage. |
| C. RabbitMQ only (RPC over MQ) | One mechanism | Awkward request/reply. Worse latency and debugging for interactive calls. |
| D. Publish directly after DB commit (no outbox) | Simpler | Dual-write: a crash between commit and publish loses the event. |
| E. Redis Streams instead of RabbitMQ | Fewer components (Redis already exists) | Weaker routing, DLQ, and tooling. FS chose RabbitMQ. Redis is a cache, not a log of record. |

## Consequences

**Positive**
- AI outages don't lose work. Jobs wait in the queue (QA-6).
- Exactly-once *effect* via at-least-once delivery + idempotency.

**Negative / accepted trade-offs**
- Eventual consistency for async results. The client polls job status.
- Outbox table needs pruning (a scheduled job deletes rows older than 7 days).

## Revisit when

- Interactive latency SLOs are missed because of the gRPC hop. Then consider co-locating.
- Event volume makes RabbitMQ a bottleneck (not expected at this scale).
