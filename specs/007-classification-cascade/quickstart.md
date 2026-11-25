# Quickstart & Validation: Classification (007)

```bash
make stack-up                                   # core-api, core-worker, ai-api, ai-worker, rabbitmq, redis, postgres
make ai-seed                                    # 500 merchants + embeddings + dictionary v1
make ai-test ai-eval                            # unit + eval (fake LLM) vs baseline
make core-test-integration                      # classify proxy, breaker, jobs via outbox/RabbitMQ, feedback, search
make mobile-test                                # cascade, queue worker, S03, M01
```

1. **On-device (US1)**: airplane mode, inject fixtures for a seed merchant, an ATM, and a personal-rule merchant → levels `dictionary`, `deterministic`, `user_rule`.
2. **Cloud (US1)**: online, unknown merchant → `retrieval` or `llm` with model/prompt stored. Stop `ai-api` → classify still 200 with `none`; restart → device retry succeeds.
3. **Async (US1 AS7, SC-006)**: backfill 300 → one job → watch RabbitMQ UI queues → results applied; kill ai-worker mid-job → messages redelivered, no duplicates.
4. **S03 (US2)**: 5 seeded reviews → confirm, change via M01 (rule created, history relabeled), P2P chip, ignore, undo, confirm all, empty state.
5. **Votes (US4)**: `scripts/dev/vote.sh <merchant> <category> --contributors 5` → dictionary v2 → device delta.
6. **Search (US5, SC-007)**: `make ai-eval-search` → report; `curl … /v1/search/interpret` with the README example.

## Measured
(record SC-001…SC-007)
