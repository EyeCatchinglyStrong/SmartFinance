# ADR-0010: Provider-agnostic LLM gateway with self-hosted fallback

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** AI lead, DevOps lead
- **Supersedes / Superseded by:** —

## Context

LLM providers change pricing, deprecate models, and may be unreachable or contractually unavailable because of sanctions (FS §9.4). Cost must be capped (G4). LLM outputs must be reproducible enough to debug ("which prompt and model produced this label?", INV-6).

## Decision

All LLM access goes through one gateway module inside the AI service:
- **Adapter interface** `complete_structured(prompt, schema) → result`. Implementations: an OpenAI-compatible HTTP adapter (covers most hosted providers and self-hosted vLLM/Ollama) and a native adapter if needed.
- **Routing**: primary → secondary → self-hosted small model, chosen from config. Hot-reloadable.
- **Resilience**: per-provider timeout, retry with jitter (max 1), circuit breaker.
- **Cost control**: token accounting, per-device daily cap (passed as a quota decision by core), and a **global daily budget breaker**. When it trips, L5 is skipped and items go to review.
- **Response cache** + request coalescing.
- **Prompt registry**: prompts live in git (`prompts/*.yaml`) with semantic versions. Each prediction records `prompt_version` and `model_id`.
- An optional egress proxy setting for restricted networks.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. In-service gateway with adapters (chosen)** | Swap providers by config. Cost caps in one place. Reproducibility. | We maintain adapters. |
| B. Call one provider SDK directly | Fastest to start | Lock-in. Outage = L5 down. Caps scattered. |
| C. Third-party LLM proxy (e.g. LiteLLM) as a separate container | Many providers out of the box | Extra container. Still need our own budget and provenance logic. Possible later as the adapter backend. |

## Consequences

**Positive**
- Survives provider loss (QA-6). Cost is predictable (QA-4).
- Shadow evaluation of a new model is a config change plus an eval run.
- A deterministic `fake` provider (keyword-to-category map built from the synonym list, fixed confidence 0.7) sits behind the same interface. CI and evals use it, so tests need no network, no API key and no spend. The real provider is selected by configuration, and a daily budget (`LLM_DAILY_BUDGET_MICRO_USD`) is enforced in Redis.

**Negative / accepted trade-offs**
- The self-hosted fallback model is weaker. The cascade compensates by raising review rate, not by guessing.

## Revisit when

- The number of providers or models exceeds what our adapters handle cleanly. Then adopt a proxy library behind the same interface.
