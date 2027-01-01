# How a transaction gets its category

A bank message says «خرید از پایانه لمیز ۸۵۰,۰۰۰ ریال». It does not say that this was coffee. Nobody
keeps typing that for every purchase, and without it an expense tracker is a list of numbers. This
feature finds the category, and asks the user only when it is not sure.

Sending every transaction to a large language model (LLM) would do that too. It would also send every
purchase off the phone, cost money each time, take seconds, and fail whenever the provider does. So
there is a **cascade**: a few levels, cheapest and most private first, and a transaction stops at the
first level that is sure enough ([ADR-0005](../architecture/adr/0005-hybrid-classification-cascade.md)).

Spec: [007](../../specs/007-classification-cascade/spec.md). Code:
[`services/ai/src/smartfinance_ai/pipeline/`](../../services/ai/src/smartfinance_ai/pipeline/).
Contract: `ClassifierService.Classify` in
[`classifier.proto`](../../proto/smartfinance/ai/v1/classifier.proto).

## The levels

```mermaid
flowchart TD
    sms[Bank message on the phone] --> rule{The user's own rule<br>for this merchant?}
    rule -- yes --> done[Category on the transaction]
    rule -- no --> template{Does the message format<br>say it? cash machine, fee}
    template -- yes --> done
    template -- no --> bundled{Brand in the list<br>bundled with the app?}
    bundled -- yes --> done
    bundled -- no --> queue[Queue on the phone]
    queue -- "scrubbed merchant name" --> core[core-api: scrub again, daily quota]
    core --> gate{PII gate of the AI service}
    gate -- "holds personal data" --> none[No category]
    gate -- clean --> dict[Dictionary]
    dict -- "not sure" --> cache[Cache]
    cache -- "not sure" --> retrieval[Retrieval]
    retrieval -- "not sure" --> llm[LLM]
    dict & cache & retrieval & llm -- "best answer" --> phone{Confidence on the phone}
    phone -- "0.80 or more" --> done
    phone -- "less" --> review[Review queue, with the suggestion]
    none --> review
```

| Level | Where | Answers from | Cost |
|---|---|---|---|
| User rule | phone | the user's own correction of the same merchant | none |
| Template | phone | the format of the message: a withdrawal at a cash machine, a bank fee. No template carries such a hint yet | none |
| Bundled brands | phone | 27 brands that ship with the app | none |
| Dictionary | AI service | 371 curated merchants, and those that enough users agreed on | nothing worth counting |
| Cache | AI service | an earlier sure answer for the same merchant, from any user | one lookup in Redis |
| Retrieval | AI service | the nearest labeled merchants, by the meaning of the name | a few ms of CPU per merchant |
| LLM | AI service | a language model that has to pick one of our categories, and sees the nearest merchants as evidence | 1 to 3 s, about 0.03 US cents per merchant |

Every answer carries its level, model, prompt version and confidence (INV-6), so a wrong one can be
traced. `GetQualityStats` counts from them which level answers how much, for the admin dashboard.

An answer that does not fit the direction of the money is dropped at every level: a salary is never
an expense. Money back from a shop is suggested as a refund.

## How sure is sure enough

Each level reports a confidence between 0 and 1. Three limits use it:

| Limit | Default | Setting | Meaning |
|---|---|---|---|
| stop | 0.90 | `SF_AI_T_AUTO` | the cascade does not ask the next level |
| suggest | 0.55 | `SF_AI_T_SUGGEST` | below it there is no category, only alternatives |
| accept | 0.80 | `PredictionApplier` in the app | the phone takes it without asking the user |

The limit to stop is higher than the one to accept, because at that point a better level can still be
asked. What the limits are worth, on the 337 labeled transactions with the LLM (five runs):

| Accept from | Accepted without asking | Right among them |
|---|---|---|
| 0.90 | 69% to 71% | 100% |
| 0.85 | 90% to 91% | 99.7% |
| **0.80** | **94% to 95%** | **99.1% to 99.4%** |
| 0.70 | 97% to 98% | 97.3% to 98.2% |
| 0.55 | 100% | 96.7% to 97.9% |

The target is at least 97% right among the accepted ones. 0.80 leaves room for real transactions
being harder than ours.

## Calibration

One limit for all levels only works if 0.9 means the same everywhere. It does not by itself: an LLM
says 0.95 to nearly everything, and the similarity of two unrelated shop names is about 0.78. So each
level has a **calibrator**, a rising curve from its raw score to how often such a score is right.

- The dictionary always says 0.97.
- The curves for retrieval and the LLM were set by hand, on the careful side. An LLM that says 1.0
  gets 0.92, and one that says 0.8 gets 0.70.
- `smartfinance-ai calibrate` fits them with isotonic regression on labeled data, and
  `SF_AI_CALIBRATION_FILE` puts the result to use. We have not done that yet. Our labeled set is
  the one we measure with, and fitting on it would only make the numbers look better.

How honest the hand-set curves are:

| The cascade says | Mean confidence | Right | Rows per run |
|---|---|---|---|
| 0.90 or more | 0.96 | 100% | 232 to 238 |
| 0.80 to 0.90 | 0.88 | 96% to 98% | 81 to 88 |
| 0.70 to 0.80 | 0.77 | 40% to 60% | 9 to 10 |
| 0.55 to 0.70 | 0.61 | 50% to 89% | 8 to 10 |

The expected calibration error is 0.06 to 0.07 (007 allows 0.08). From 0.80 up the cascade is better
than it says. Just below, it is worse, and that is the side where it does no harm: those answers go to
the review queue, so the user sees them anyway.

## Does it work

Measured on 2027-01-01 and 02 on
[`golden_v1.jsonl`](../../services/ai/evals/datasets/golden_v1.jsonl), 337 synthetic transactions in 46
of 47 categories. Ten runs with `gpt-5.4-mini`:

| | Target | Without the LLM | With the LLM |
|---|---|---|---|
| Right category, nothing to correct | 90% | 86.9% | 96.7% to 98.2% |
| Right among those accepted at 0.90 | 97% | 100% | 100% |
| No category at all | | 8.9% | 0% |
| Answered by the LLM | under 10% | 0% | 35.6% to 37.4% |
| 50 transactions, p95 | 3 s | 0.1 s | 2.5 to 3.4 s |

**Read these with care.**

- The transactions are made up, and the author of the cascade wrote and labeled them. A second
  person has not checked the labels yet (007 T005). Real merchants will score lower.
- More than 40% of the set are merchants the dictionary does not know, on purpose. That is why the
  LLM answers so much of it. Real traffic repeats the same few shops, so the share to watch is the
  one that `GetQualityStats` measures there.
- One transaction is 0.3 points, and the LLM does not answer the same way twice.

Six to eleven of the 337 are wrong in a run, and they are mostly the same ones:

- Two categories fit. A film subscription is a subscription and also streaming, and a landline bill is
  a bill first.
- The message does not say why the money moved: a card-to-card transfer read as a salary, a debt paid
  back to a friend read as a loan instalment, money for a project read as other income.

More numbers, other models and every dataset: [`services/ai/evals/README.md`](../../services/ai/evals/README.md).

```bash
cd services/ai
make eval                                   # no LLM, as in CI, fails below evals/gates.offline.json
uv run smartfinance-ai eval                 # with the LLM if SF_AI_LLM_* is set
```

## What leaves the phone

Only transactions that the phone could not answer, and of those only: the merchant name, the
direction, the kind of transaction, the bank, and the order of magnitude of the amount ("millions").
Never the message, the amount, the date or the account. core-api knows which device asks, because of
the quota, and does not tell the AI service.

The name passes three checks, and each assumes the one before it has failed:

1. The phone masks card numbers, IBANs, phone and account numbers, and names after «به نام».
2. core-api does the same again.
3. The PII gate of the AI service **refuses** a name that still holds any of that. It does not repair
   it, because a hit means that a scrubber is broken, and `pii_gate_hits_total` should show it.

A refused transaction gets no category and leaves no trace: nothing is cached, learned or logged. A
test sends 85 strings with personal data through every RPC and event, and then looks for them in the
tables, Redis, the prompts and the log.

## What it costs, and what stops it from costing more

The 337 transactions took 17 LLM calls, 41,700 tokens and 4 US cents (`gpt-5.4-mini`, 0.75 and 4.50 USD
per million tokens in and out).

- **Most questions never reach the LLM.** The phone answers first, then the dictionary. An answer of
  0.90 or more stays in the cache for 7 days, for all users.
- **Ten merchants share one call**, because the instructions and the 62 categories are needed only once
  per call. A merchant is asked about once per request, however often it was visited.
- **The same question at the same time is asked once** (single flight).
- **A daily budget.** 2,000,000 tokens per replica, about 2 USD. When it is used up, the other levels
  go on alone.
- **Quotas.** 300 transactions per device and day, 150 for guests.

The cost is integers all the way, from tokens to cents: `llm_cost_usd_cents_total`, and the same number
on the admin dashboard.

## When something is slow or down

| What | What happens |
|---|---|
| A level fails, or needs more than 6 s | it is skipped, and the best answer so far counts |
| The LLM provider fails | one retry, then the second provider. After five failures in a row a provider is left out for 30 s |
| The LLM provider hangs | its 4 s and the retry use up the 6 s of the level, so the second provider only gets its turn once the first is left out |
| No LLM at all | the other levels answer, as in the column "Without the LLM" |
| The AI service does not answer core within 8 s | every transaction of the request comes back without a category |

## How it gets better

A correction counts for the user at once: it becomes a rule on the phone, for this merchant and all its
open transactions. If the user agreed to share corrections, it is also a vote, with an HMAC in place of
an id. When five different users give a merchant the same category, and at least 80% of its voters
agree, it goes into the dictionary for everybody. It leaves again when the votes change, or when an
admin takes it back. Five, so that nobody can be recognized by it or change alone what others see.

## Known limits

- When the AI service is down, the phone takes its transactions off the queue as if "no category" were
  the answer, and does not ask again.
- The phone does not fetch the dictionary yet, so a merchant learned from users is found on the server
  and not on the phone. Before it can, both have to build the merchant key the same way: the phone
  keeps spaces and words like «فروشگاه», the service drops them.
- About two in three LLM answers are between 0.80 and 0.90: sure enough for the phone, not for the
  cache. The next user with the same merchant costs a call again.
- The LLM may answer with a parent category («قبوض») instead of the right leaf.
- The phone's 0.80 is a constant in the app. Changing it needs a release.
