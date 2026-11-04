# Evals

Measures the production cascade on labeled data (architecture QA-5, QA-10).

```bash
make eval                      # offline: no LLM, gated by gates.offline.json (CI)
SF_AI_LLM_BASE_URL=... SF_AI_LLM_MODEL=... SF_AI_LLM_API_KEY=... \
  uv run smartfinance-ai eval --report evals/reports/llm.json   # with a real LLM
```

## Datasets

`datasets/golden_v1.jsonl`: one transaction per line:

```json
{"id": "g001", "merchant_text": "اسنپ", "direction": "debit",
 "transaction_type": "purchase", "expected": "transport.ride_hailing", "tags": ["seed"]}
```

Synthetic data only. Never put real SMS, card numbers, or anything copied from
someone's phone here (FS §12). Tags group cases for per-tag accuracy: `seed`
(merchants in the curated dictionary), `unseen` (need retrieval or the LLM),
`direction` (refunds and income), `pii`, `noise`, `hard`.

## Gates

`gates.offline.json` is a **regression gate**, not the product target. It pins
what the deterministic levels achieve today so a change that breaks normalization
or the dictionary fails CI. Raise it when a change improves the numbers. The
product targets (≥ 90% accuracy, ≥ 97% auto-accept precision, < 10% LLM share)
are checked with the LLM and retrieval levels enabled.

## Baseline (offline, 2026-10-18)

| metric | value |
|---|---|
| accuracy (no correction) | 60.7% |
| auto-accept precision | 100.0% |
| uncategorized | 39.3% |

All misses are `unseen`, `direction`, `noise`, or `pii` cases, the long tail
that retrieval (L4) and the LLM (L5) are for. Known normalizer gap: payment-channel
phrases like "پرداخت اینترنتی" are not stripped from merchant keys yet (g003).
