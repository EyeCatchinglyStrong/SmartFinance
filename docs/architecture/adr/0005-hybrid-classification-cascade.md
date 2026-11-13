# ADR-0005: Confidence-gated hybrid classification cascade, device-first

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** AI lead, Frontend lead
- **Supersedes / Superseded by:** —

## Context

The targets are ≥ 90 % correct categories without correction, cloud LLM share < 10 %, and zero identifying data to the cloud. FS §6.2 describes "rules → local model → cloud LLM". Still to decide: the exact levels, *where* each runs, *how* the system decides to escalate, and how confidences from different levels can be compared.

## Decision

An ordered cascade. Each level returns `(category_id, calibrated_confidence, provenance)`.

| Level | Where | Mechanism |
|-------|-------|-----------|
| L0 | Device | **User rules**: exact merchant key → category (from the user's own corrections) |
| L1 | Device | **Deterministic type rules** from the template (ATM → Cash, bank fee → Fees, internal transfer → excluded) |
| L2 | Device | **Global merchant dictionary snapshot** (exact merchant key, delta-synced) |
| L3 | Device (phase 2) | On-device small model (TFLite), distilled from L5 labels |
| — | Cloud | **Prediction cache** keyed by `(merchant_key, taxonomy_v, prompt_v, model_id)` |
| L4 | Cloud | **Retrieval**: embedding kNN over labeled merchants (pgvector) |
| L5 | Cloud | **LLM** with retrieved few-shot examples. Output constrained to category enum. |

Escalation rule:
- Stop at the first level with confidence ≥ `t_auto`, and auto-accept.
- If the final best is ≥ `t_suggest`, mark `needs_review` with the suggestion.
- Otherwise mark it uncategorized for review.

Each level is calibrated with isotonic regression on a held-out set, so `t_auto` means the same precision everywhere. `t_auto` is tuned for auto-accepted precision ≥ 97 %.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Device-first calibrated cascade (chosen)** | Lowest cost and exposure. Works offline for most items. Explainable provenance. | More components. Calibration upkeep. |
| B. LLM for everything | Simplest. High accuracy. | Cost ×10 (FS §7.4). Every merchant leaves the device. Latency. Provider outage = total outage. |
| C. Server-side cascade only | One implementation | Every transaction leaves the device. No offline. Higher load. |
| D. Uncalibrated fixed order (first hit wins) | Simple | Over-trusts weak levels. Thresholds not comparable across levels or versions. |

## Consequences

**Positive**
- Cost per user falls as users grow, because the cross-user cache and dictionary hit rates rise.
- Graceful degradation (QA-6). Without the LLM, L0–L4 still answer.
- Provenance on every prediction lets us measure the LLM share live.
- The auto-accept threshold is configuration, not code. `CLASSIFY_T_AUTO` defaults to a calibrated confidence of 0.80: at or above it a prediction is stored as `auto`, below it as `needs_review`. It can be tuned without a release, for example after a calibration refit.

**Negative / accepted trade-offs**
- The dictionary snapshot on device costs storage (target ≤ 2 MB compressed for top merchants).
- Calibration must be refit when a model or prompt changes. This is automated in the eval pipeline.

## Revisit when

- L3 on-device model reaches parity with L4/L5 on evals. Then shrink cloud levels.
- Evals show L4 adds < 1 pp over L2+L5. Then remove it.
