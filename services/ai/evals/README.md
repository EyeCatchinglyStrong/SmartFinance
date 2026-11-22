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
or the dictionary fails CI. Raise it when a change improves the numbers. It sits
a few points under the local numbers on purpose: the int8 embedding model scores
two borderline `unseen` cases differently on the Linux CI runner than on a Mac
(87.5% accuracy and 10.7% uncategorized in CI on 2026-11-22, against 91.1% and
7.1% locally), and one case is 1.8 points. The product targets (≥ 90% accuracy, ≥ 97% auto-accept precision, < 10% LLM share)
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

## Results with a real LLM

`llama3.1:8b` on a local Ollama (a small self-hosted model of the fallback class, ADR-0010),
prompt `classify@1.1.0` with few-shot examples, 2026-11-04:

| metric | offline | with this LLM |
|---|---|---|
| accuracy (no correction) | 91.1% | 96.4% |
| auto-accept precision | 100.0% | 100.0% |
| uncategorized | 8.9% | 0.0% |
| macro F1 | 0.857 | 0.954 |
| LLM share | 0% | 19.6% |

Still 56 synthetic cases, and the set was used while building the cascade, so this is
an upper bound rather than a forecast. The LLM share is high because this set is the tail
by construction; real traffic is mostly answered on the device first. The misses are
g041 and g042: restaurants the model called a cafe and an online shop. A hosted model has
not been measured (open question Q3); latency here says nothing about one.

## Semantic search

`make eval-search` runs `datasets/search_v1.jsonl`: 52 labeled queries (direct, and
paraphrases that avoid the words of the phrases being searched) and 20 out-of-scope
queries. A pass is the expected category among the top 3. Thresholds were picked on the
`tune` split; these numbers are the `holdout` split, measured on 2026-11-04:

| metric | keyword (old) | semantic (new) |
|---|---|---|
| right category first | 69.2% | 92.3% |
| right category in top 3 | 73.1% | 96.2% |
| same, paraphrases only | 60.0% | 100.0% |
| out-of-scope query gets a result | 30.0% | 60.0% |
| in-scope query gets no result | - | 0.0% |

Read these with care:

- 36 held-out queries. One query is 3.8 points; one out-of-scope query is 10.
- The same author wrote the queries and `search_terms_v1.json`, and the keyword baseline
  searches those phrases too. Real queries from users will score lower on both.
- Out-of-scope leakage is the known weakness. On the tune split it was 20%, on holdout
  60%, so treat it as unsolved: similarities of unrelated Persian sentences overlap real
  matches on this model, and CSLS (`retrieval/csls.py`) narrows that without closing it.
  What the user sees is a category chip that filters nothing relevant, not a wrong answer.
  Plain cosine with a threshold had to give up about a quarter of recall to do the same.

## Help assistant

`make eval-rag` runs `datasets/help_questions_v1.jsonl`, retrieval only, no LLM. Holdout
split, 2026-11-04, threshold picked on the tune split:

| metric | value |
|---|---|
| right article first | 72.7% |
| right article in top 3 | 100.0% |
| in-scope question refused | 0.0% |
| out-of-scope question reaches the LLM | 50.0% |

15 held-out questions, so one question is 6.7 points. Out-of-scope questions passing
retrieval are the LLM's to refuse. With `llama3.1:8b` all of these were refused with no
leak: stock advice, loan and crypto-price questions, a prompt-injection attempt, a request
for other users' data. It also refused one it should have answered ("کلید خصوصی کیف پولم رو
باید وارد کنم؟"): a small model errs toward refusing, the safer direction.

The corpus was written from `docs/features-and-scope.md`, so it is only as true as that
document. Update `knowledge/data/help_v1.jsonl` when the product changes.
