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
(merchants in the curated dictionary), `keyword` (contains a dictionary keyword but is
not a dictionary merchant), `unseen` (need retrieval or the LLM), `direction` (refunds and
income), `pii`, `noise`, `hard`.

337 rows across 46 of the 47 leaf categories since 2026-12-09 (it was 56; the one left out
is `other.uncategorized`, the fallback). How they were written and labeled, and the pending
second-labeler pass, is in [`datasets/LABELING.md`](datasets/LABELING.md).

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

| metric | baseline 2026-10-18 (cache, dictionary) | + retrieval L4, 2026-10-21 | + hardening, 2026-11-04 | 337 rows, 2026-12-09 |
|---|---|---|---|---|
| accuracy (no correction) | 60.7% | 85.7% | 91.1% | 86.9% |
| auto-accept rate | 60.7% | 66.1% | 67.9% | 60.2% |
| auto-accept precision | 100.0% | 100.0% | 100.0% | 100.0% |
| uncategorized | 39.3% | 14.3% | 8.9% | 8.9% |
| `unseen` accuracy | 0% | 68.8% | 68.8% | 58.3% |

The last column is the same code on the grown set, not a regression: the new rows are
harder on purpose (84 `unseen`, 83 `keyword`, 26 `hard`). Measured level distribution on
337 rows: dictionary 195 (57.9%), retrieval 112 (33.2%), none 30 (8.9%). Per tag: `seed`
100%, `keyword` 89.2%, `hard` 76.9%, `direction` 72.0%. The accuracy gate moved from 0.86
to 0.84 with the set: 86.9% locally left a margin of three rows, and the CI runner's int8
model is known to score borderline rows differently (see Gates).

In 2027-01 the curated list grew from 189 to 709 businesses. None of the new ones is in this set, so
the set says little about them: 86.6% without the LLM (one row less), 96.7% and 97.6% with it. Asked
about the 520 new ones, the service got 39.6% right before it knew them, and 83.8% with the LLM, which
it had to call for nine out of ten.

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
g041 and g042: restaurants the model called a cafe and an online shop.

### 337 rows with the hosted LLM, 2027-01-01

`gpt-5.4-mini` through the AvalAI gateway, prompt `classify@1.1.0`, default timeouts (6 s a level,
4 s a call), five runs:

| metric | offline | `gpt-5.4-mini` |
|---|---|---|
| accuracy (no correction) | 86.9% | 97.3% to 98.2% |
| auto-accept precision | 100.0% | 100.0% |
| uncategorized | 8.9% | 0.0% |
| macro F1 | 0.814 | 0.914 to 0.932 |
| LLM share | 0% | 35.9% to 37.4% |
| p95 batch latency | 112 ms | 2,485 to 3,364 ms |

The model answers the same row differently from one run to the next, so read one or two rows of
change as noise. Five rows are wrong in at least four of the five runs: a landline bill answered with
the parent id `bills` (g230), lending read as a loan instalment (g298), an incoming card-to-card
read as salary (g306), freelance income and other income read as each other or as salary (g310,
g320). The last four are about the direction or the purpose of a transfer, which the text hardly
shows.

The LLM share is far over the < 10% target. This set is the tail by construction, so the number to
watch is `classify_predictions_total{level="llm"}` on real traffic.

One run each of the other models the account can use:

| model | accuracy | uncategorized | p95 | voice, right row first |
|---|---|---|---|---|
| `gpt-5.4-mini` | 97.6% | 0.0% | 2,919 ms | 100% |
| `gpt-6-luna` | 96.4% | 1.2% | 5,610 ms | 92.3% |
| `gpt-5.4-nano` | 95.0% | 1.5% | 3,427 ms | 76.9% |

`gpt-5.4-mini` costs 0.75 and 4.50 USD per million tokens in and out. For
`llm_cost_usd_cents_total` set `SF_AI_LLM_INPUT_USD_PER_1K=0.00075` and
`SF_AI_LLM_OUTPUT_USD_PER_1K=0.0045`.

### The same with `gpt-4o-mini`, 2026-12-09

Kept because it is why the timeouts are what they are. Prompt `classify@1.1.0`:

| metric | offline | LLM, old 2.5 s level timeout | LLM, 15 s timeout |
|---|---|---|---|
| accuracy (no correction) | 86.9% | 86.9% | 94.1% |
| auto-accept precision | 100.0% | 100.0% | 100.0% |
| uncategorized | 8.9% | 8.9% | 0.6% |
| LLM share | 0% | 1.8% | 24.9% |
| p95 batch latency | 112 ms | 2,460 ms | 3,301 ms |

**The old defaults (2.5 s a level, 2 s a call) let the hosted LLM answer 6 rows in 337**:
nearly every call was cut off, so production behaved as if there were no LLM. The defaults
are now 6 s a level and 4 s a call, above the 3.3 s p95 measured here and below core's 8 s
`CLASSIFY_TIMEOUT`.

The 20 misses at 15 s, worth reading in the second labeler pass:

- **Income and transfers** (12): freelance income read as salary or other income
  (g310–g312), incoming card-to-card read as salary or as an outgoing transfer (g306,
  g307), refunds read as transfers (g038, g039, g323, g324), other income as gift or
  salary (g319, g320), lending as a loan instalment (g298). Retrieval ignores direction:
  «انتقال از <CARD>» (credit) lands on `transfer.to_person`.
- **Neighbouring categories** (5): streaming plans as subscriptions (g264, g265), a landline
  bill as utilities (g230), a gift shop as groceries (g285), a mixed café-restaurant as a
  games venue (g332).
- **Parent ids** (2): the LLM answered `entertainment` and `transfer` instead of a leaf
  (g272, g323), which the schema allows today.
- **No answer** (2): g225, g243.

g323 is in two groups, so the four add up to 21.

## Semantic search

`make eval-search` runs `datasets/search_v1.jsonl`: 52 labeled queries (direct, and
paraphrases that avoid the words of the phrases being searched) and 20 out-of-scope
queries. A pass is the expected category among the top 3. Thresholds were picked on the
`tune` split; these numbers are the `holdout` split, measured on 2027-01-01:

| metric | keyword (old) | semantic (new) |
|---|---|---|
| right category first | 61.5% | 88.5% |
| right category in top 3 | 76.9% | 92.3% |
| same, paraphrases only | 70.0% | 90.0% |
| out-of-scope query gets a result | 30.0% | 60.0% |
| in-scope query gets no result | - | 3.8% |

One query less than in November (92.3%, 96.2%, 100%). The shared taxonomy of #487 changed the
labels that are embedded, and «latte and cappuccino» no longer comes close enough to one. With
the old labels the old numbers come back.

Read these with care:

- 36 held-out queries. One query is 3.8 points; one out-of-scope query is 10.
- The same author wrote the queries and `synonyms.fa.yaml`, and the keyword baseline
  searches those phrases too. Real queries from users will score lower on both.
- Out-of-scope leakage is the known weakness. On the tune split it was 20%, on holdout
  60%, so treat it as unsolved: similarities of unrelated Persian sentences overlap real
  matches on this model, and CSLS (`retrieval/csls.py`) narrows that without closing it.
  What the user sees is a category chip that filters nothing relevant, not a wrong answer.
  Plain cosine with a threshold had to give up about a quarter of recall to do the same.

## Ledger search

`make eval-ledger-search` runs `datasets/search_golden_v1.jsonl`: 48 questions about the ledger and
the filter each one should give, 11 for tuning and 37 held out. All are asked on 1405-08-15, a
Friday. Each part of the filter counts on its own, over every query, because a part that should be
empty and is not hides rows too. Held-out split, 2027-01-01:

| metric | no LLM | `gpt-5.4-mini`, three runs |
|---|---|---|
| right categories, keyword search (old) | 51.4% | 51.4% |
| right categories | 86.5% | 97.3% |
| right merchants | 100.0% | 97.3% |
| right dates, right amounts | 100.0% | 100.0% |
| right direction | 94.6% | 100.0% |
| right words to search for | 94.6% | 100.0% |
| whole filter right | 83.8% | 97.3% |
| answered by rules and catalog alone | 62.2% | 62.2% |

One query is 2.7 points. How it works, what the LLM-worded queries add to these numbers, and how to
read them: [`docs/ai/semantic-search.md`](../../../docs/ai/semantic-search.md).

A line of the set holds only the parts that are not empty. `category_ids_ok` and `direction_ok` are
answers that are right as well:

```json
{"id": "q01", "query": "قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان", "split": "tune",
 "category_ids": ["food.cafe"], "direction": "debit",
 "jalali_from": "1405-07-01", "jalali_to": "1405-07-30", "amount_min_minor": 2000000}
```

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
