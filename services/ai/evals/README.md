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
are checked with the LLM level enabled too.

## Results (offline, no LLM)

| metric | baseline 2026-10-18 (cache, dictionary) | + retrieval L4, 2026-10-21 | + hardening, 2026-11-04 |
|---|---|---|---|
| accuracy (no correction) | 60.7% | 85.7% | 91.1% |
| auto-accept rate | 60.7% | 66.1% | 67.9% |
| auto-accept precision | 100.0% | 100.0% | 100.0% |
| uncategorized | 39.3% | 14.3% | 8.9% |
| `unseen` accuracy | 0% | 68.8% | 68.8% |

With retrieval the offline run needs the embedding model (`make eval` runs
`make model` first). Indexing only the merchant seed, without the taxonomy-label
anchors (`SF_AI_RETRIEVAL_LABEL_ANCHORS=false`), gives 64.3% and one wrong
suggestion (a restaurant shown as cafe, never auto-accepted): the seed holds
only brands, so it helps spelling variants ("شارژ ایرانسل", "فروشگاههای زنجیره ای
رفاه") but not generic merchants ("داروخانه دکتر احمدی"). The anchors do that.

Read the retrieval numbers with care:

- 56 cases. One case is 1.8 points.
- The neighbour-vote temperature (0.01) was picked by comparing 0.01 / 0.02 / 0.03
  on this set (85.7 / 73.2 / 69.6%). The calibration prior was set beforehand and
  not tuned here.
- Some `unseen` texts are close to taxonomy labels by construction
  ("برداشت از خودپرداز" is the `cash.atm` label verbatim). Real tails will be
  harder. A held-out set of real anonymized merchants is the next step before
  trusting retrieval auto-accepts.

Remaining misses (5): salary, restaurant vs cafe / pizza, and books / clothing,
whose label match stays below `t_suggest`. Refunds (a credit from a known expense
merchant) and payment-channel noise ("پرداخت اینترنتی") are now handled.
