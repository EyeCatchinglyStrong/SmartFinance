# ADR-0012: Contract-first integration, REST/OpenAPI external, gRPC/protobuf internal

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** All leads
- **Supersedes / Superseded by:** —

## Context

Three teams (frontend, backend, AI) must work in parallel from week one, with heavy use of coding agents (FS §12). Without a fixed contract, parallel work turns into integration hell, and generated code drifts from what the other side actually serves.

## Decision

- **Contracts are written and reviewed before implementation** and live in the repo:
  - `services/core/api/openapi.yaml` (OpenAPI 3.1) for client ↔ core
  - `proto/smartfinance/ai/v1/*.proto` for core ↔ ai
  - JSON Schemas under `contracts/events/` for CloudEvents payloads
- **Generated code only**: Dart API client, Go server stubs/types (oapi-codegen), gRPC stubs (buf generate).
- **CI gates**: `buf lint`, `buf breaking` against `main`, `oasdiff breaking`, and schema validation of event fixtures.
- **Versioning**: additive changes within `v1`. Breaking changes need `v2` side by side and a deprecation window.
- Each side gets a **mock** of the other from the contract (Prism for OpenAPI, a stub gRPC server), so teams don't block each other.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Contract-first with generation and CI gates (chosen)** | Parallel work. Agents generate against a fixed spec. Breaking changes caught in PR. | Upfront design time. Codegen tooling to set up. |
| B. Code-first (generate spec from handlers) | Less upfront work | Spec follows code, so consumers learn about breaks late |
| C. REST everywhere | One style | Weaker typing internally. No codegen-enforced compatibility. |
| D. gRPC to mobile too (gRPC-Web) | One style | Harder debugging, proxies, and web support. FS chose REST for the app. |

## Consequences

**Positive**
- Integration risk is front-loaded and cheap. Contracts double as documentation for grading.

**Negative / accepted trade-offs**
- Contract changes need cross-team review, which is slower for small tweaks. Accepted.

## Revisit when

- Contract churn becomes the main delivery bottleneck. Then review granularity, not the principle.
