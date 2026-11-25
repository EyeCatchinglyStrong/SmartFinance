# ADR-0004: Implement the AI service in Python (amends FS §7.2)

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** AI lead, Backend lead
- **Supersedes / Superseded by:** Amends FS §7.2 row "LLM: gateway written in Go"

## Context

FS §7.2 places the LLM behind "an internal gateway written in Go". Since then the AI scope has grown well past a gateway:
- embedding-based retrieval
- confidence calibration
- feedback aggregation
- template induction
- an evaluation harness that gates CI
- later, distilling an on-device model

These need the ML ecosystem (embedding runtimes, scikit-learn calibration, dataset tooling, provider SDKs, TFLite conversion), which is mature in Python and thin in Go.

## Decision

Implement `ai-api` and `ai-worker` in **Python 3.12**, using `grpcio` for the gRPC server, `pydantic` for schemas, and `uv` for dependency locking. Lint and type-check with `ruff` and `mypy --strict`. The service talks to `core` **only** through the protobuf contract and CloudEvents (ADR-0012), so the language choice is invisible to other teams.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Python service (chosen)** | Native ML ecosystem. Fastest iteration on prompts and evals. Same language for training, eval, and serving. | Second backend language. Slower runtime (irrelevant: LLM latency dominates). AI bus factor. |
| B. Go gateway, per FS | One backend language. Fast. | Retrieval, calibration, induction, eval, and distillation would need a separate Python toolchain anyway, so the logic ends up split across two languages. |
| C. Go gateway + Python offline tooling only | Serving in Go | Training/serving skew: normalization and features implemented twice, in two languages. Classic ML failure mode. |

## Consequences

**Positive**
- One implementation of normalization, features, and calibration for both eval and serving. No skew.
- The eval harness can import the production pipeline directly (QA-10).

**Negative / accepted trade-offs**
- Two toolchains in CI and two base images. DevOps cost is moderate.
- Bus factor on AI. Mitigated by a contract-first proto, the eval suite as an executable spec, a backend engineer pairing on the service, and docs.

## Revisit when

- The AI service's responsibilities shrink back to a pure gateway (e.g. all ML moves on device).
- Production profiling shows Python CPU as the bottleneck (unlikely, since LLM and network dominate).
