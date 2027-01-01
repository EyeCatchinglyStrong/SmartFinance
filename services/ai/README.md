# SmartFinance AI service

Classifies scrubbed transaction text into the global category taxonomy, serves the
merchant knowledge base, and learns from user feedback. Architecture:
[`docs/architecture`](../../docs/architecture/architecture.md), especially §8.3 and
ADR-0004 / ADR-0005 / ADR-0010.

It never receives raw SMS, account numbers, balances, or user identity (INV-1, INV-2).

## Requirements

- Python 3.12
- [uv](https://docs.astral.sh/uv/) (`brew install uv`)
- Docker (for image builds)

## Commands

```bash
make sync        # install locked dependencies into .venv
make check       # lint + typecheck + tests with coverage (what CI runs)
make model       # fetch the pinned embedding model into .models/ (resumable, hash-checked)
make eval        # offline eval on evals/datasets, fails if below evals/gates.offline.json
make eval-search # semantic vs keyword search on labeled queries, gated
make eval-ledger-search # a question about the ledger to its filter, gated
make eval-rag    # help assistant retrieval on labeled questions, gated
make fmt         # auto-format
make test-integration  # tests against real Postgres, Redis, RabbitMQ (Docker)
make e2e               # the real image, real services, checked from outside (Docker)
make docker-build                                             # Docker Hub
make docker-build PYTHON_IMAGE=docker.arvancloud.ir/python:3.12-slim   # via mirror
make proto       # regenerate gRPC code after editing ../../proto
```

Run the CLI:

```bash
uv run smartfinance-ai version
uv run smartfinance-ai check-config
uv run smartfinance-ai serve        # gRPC API on :50051 (ai-api role)
uv run smartfinance-ai worker       # consume events from RabbitMQ (ai-worker role)
uv run smartfinance-ai migrate      # apply schema migrations with SF_AI_MIGRATE_POSTGRES_DSN (owner)
uv run smartfinance-ai migrate --down-all   # drop every table of schema ai; refused in staging and prod
uv run smartfinance-ai calibrate --dataset <split> --out calibration.json
uv run smartfinance-ai report --days 7   # level mix and decision rates from the call log
uv run smartfinance-ai drift --days 7    # that week against the one before it
uv run smartfinance-ai label-queue --out queue.jsonl   # merchants worth labeling next
uv run smartfinance-ai download-model --dir /models/multilingual-e5-small
```

## Classification cascade

Cheapest first; an item stops at the first level whose calibrated confidence
reaches `SF_AI_T_AUTO` (ADR-0005):

| Level | Answers from | Cost |
|-------|--------------|------|
| dictionary | exact merchant key in the curated / promoted dictionary; a credit from a known expense merchant is suggested as a refund | dict lookup |
| cache | earlier confident retrieval or LLM answers for the same merchant key, across users | dict lookup |
| retrieval | nearest labeled merchants by sentence embedding | ~5 ms CPU per batch |
| LLM | enum-constrained LLM call | network, tokens |

### Retrieval (L4)

`intfloat/multilingual-e5-small` (MIT, 384-d, int8 ONNX export, 118 MB), run on CPU
with ONNX Runtime; no torch in the image. The repository revision and the SHA-256
of every file are pinned in `retrieval/model.py`; the model id on each prediction
includes the revision.

The index holds the curated merchant seed and, by default, every leaf category's
Persian and English label as anchors ("کافه" → `food.cafe`). It is in memory and
built at startup in about a second; a pgvector store replaces it behind the same
`VectorIndex` protocol later. Texts go through the model one at a time: the int8
export quantizes activations per tensor, so batching would make a merchant's
vector depend on the other merchants in the request.

Score = best similarity of the winning category × its share of the neighbour
vote (neighbours weighted by `exp((sim − top) / 0.01)`, after dropping categories
that contradict the money direction), mapped through `RETRIEVAL_PRIOR` in
`pipeline/calibration.py`. The prior is hand-set, not fitted: refit it on labeled
data before trusting retrieval auto-accepts.

Model files are not baked into the image. The image sets
`SF_AI_EMBEDDING_MODEL_DIR=/models/multilingual-e5-small`; mount a volume there
and fill it once with `download-model` (for example from an init container). If
the files are missing, the service logs a warning and runs without retrieval.

## Semantic search

`KnowledgeService.SemanticSearch` answers "which categories and merchants does this
sentence mean?" (`کجا قهوه خوردم` → `food.cafe`). The ledger stays on the device: the app
filters its own transactions by the result, so only the query crosses the network. A query that
holds personal data is refused (see [PII gate](#pii-gate)), and no query is logged or stored.

Categories are ranked by hubness-corrected similarity (`retrieval/csls.py`) over the
taxonomy labels and the synonyms in `catalog/taxonomy/synonyms.fa.yaml`, the list the app's
category picker uses too (`make generate-taxonomy` copies it). Comparison with keyword search:
[`evals/README.md`](evals/README.md#semantic-search).

`KnowledgeService.InterpretLedgerQuery` goes further and answers with a filter: «قهوه‌های ماه پیش
بالای ۲۰۰ هزار تومان» → `food.cafe`, 1405-07-01 to 1405-07-30, at least 2,000,000 Rials. Rules read
dates and amounts, the catalog reads the names it knows, and the LLM chooses among what retrieval
found for the words that are left. How and how well:
[`docs/ai/semantic-search.md`](../../docs/ai/semantic-search.md).

## Help assistant (RAG)

`KnowledgeService.Answer` answers questions about the app from the help articles in
`knowledge/data/help_v1.jsonl`, with citations. Flow: PII gate → embed → hubness-corrected
retrieval → if nothing is close, refuse without calling the LLM → otherwise the LLM answers
from the retrieved articles only, in a schema whose citations are an enum of article ids →
an answer with no valid citation is not shown. If the LLM is down the top article itself is
the answer (`extractive = true`). The corpus holds public product documentation only. Try
it: `uv run smartfinance-ai ask "وقتی بودجه ام تموم بشه خبردار میشم؟"`.

## gRPC API

Contract: [`proto/smartfinance/ai/v1`](../../proto/README.md).

| Service | RPC |
|---------|-----|
| `smartfinance.ai.v1.ClassifierService` | `Classify` (≤ 50 items) |
| `smartfinance.ai.v1.KnowledgeService` | `GetDictionaryDelta`, `SemanticSearch`, `InterpretLedgerQuery`, `Answer` |
| `smartfinance.ai.v1.KnowledgeAdminService` | `ListConflicts`, `ResolveConflict`, `RevertPromotion` |
| `smartfinance.ai.v1.TemplateInductionService` | `SubmitSkeletons` (≤ 20), `ListClusterSamples`, `RejectProposal` |
| `smartfinance.ai.v1.QualityService` | `GetQualityStats` (24 hours, 7 days, 30 days) |
| `grpc.health.v1.Health` | `Check`, `Watch`: use for K8s `grpc` liveness/readiness probes |

Server reflection is on everywhere but in production, so `grpcurl` can list and call these.

On SIGTERM the server reports NOT_SERVING, then drains in-flight calls for up to 10 s.

### Health over HTTP

`serve` also answers two paths on `SF_AI_HEALTH_PORT` (8081). The port is internal and must
not be published (INV-4).

| Path | Answer |
|------|--------|
| `/healthz` | 200 `{"status":"alive"}` whenever the process runs, also while the model loads |
| `/readyz` | 200 or 503 with one entry per dependency, e.g. `{"status":"not_ready","checks":{"grpc":"ok","database":"fail","model":"ok"}}` |

`grpc` is the RPC server, from the end of the start-up to SIGTERM. `database` is asked for
only with `SF_AI_POSTGRES_DSN` set, `model` only with retrieval enabled. A check gets one
second. The answers never hold a host, a login, or an error text.

The gRPC health service stays SERVING when the database is away: the dictionary is in
memory, and most classifications still work. core-api asks that one.

## Administration

`KnowledgeAdminService` is how core-api's admin surface reviews what was learned from feedback
(§7.4). Authorizing the admin audience and auditing each call are core's job.

| RPC | Effect |
|-----|--------|
| `ListConflicts` | Merchants waiting for a decision, oldest first, with current vote counts |
| `ResolveConflict` | `category_id` makes a curated entry; `dismiss` closes it with no dictionary change. Either way its votes are discarded |
| `RevertPromotion` | Undoes the last promotion and discards its votes. Curated entries are left alone |

Responses hold only merchant keys and vote counts (INV-9), and `ListConflicts` shows only
merchants at least `SF_AI_PROMOTION_K` contributors vote on right now. Erasing users or ageing
out votes can take one below that; it is then hidden, and the next retention purge removes it.

Changes reach this process at once and other processes within `SF_AI_DICTIONARY_REFRESH_S`.
`ai-api` has no broker connection, so these calls publish no `dictionary.updated`: core gets
`dictionary_version` in the response and invalidates its dictionary cache from that. A change
with no merchant text behind it (these two) drops the merchant from the retrieval index, since
it cannot be re-embedded. Its exact key still answers from the dictionary level, and spelling
variants fall through to the later levels.

## Unknown message formats

A device that cannot read a bank message with any template may send its structure: the message
with every value replaced by a placeholder (§7.5). core-api forwards these to
`TemplateInductionService`, which decides what may be kept and which of them are one format.

1. **Gate** (`induction/pii_gate_skeleton.py`). On top of the PII gate every text goes through,
   a skeleton is refused for one digit in any script, for anything in brackets that is not a
   known placeholder, for any given name of the lexicon wherever it stands, and for an unknown
   word behind «آقای»/«خانم» or before «عزیز»/«گرامی». Refusals are counted in
   `pii_gate_hits_total{stage="skeleton"}` and answered as `rejected_pii`, so one bad skeleton
   does not cost a device the rest of its batch. The table itself refuses digits once more.
2. **Cluster** (`induction/cluster.py`). Two messages are one format when they agree in the
   bank's wording, in the meaning of each number, and in the line breaks. Merchants, notes,
   spacing, the unit, and how many digits an amount had do not count. The meaning of a number
   comes from the words in front of it: «مانده» makes it a balance, «کارت» a card.
3. **k devices**. A cluster exists for an admin once `SF_AI_INDUCTION_MIN_DEVICES` devices have
   sent it; below that the answer is the same as for a cluster that does not exist. In a sample
   every word that fewer devices sent in that place is shown as `<TEXT>`. That covers the rare
   name the lexicon does not have.
4. **Propose** (`induction/propose.py`, in `ai-worker`). Every `SF_AI_INDUCTION_INTERVAL_S`
   seconds each format that enough devices sent and that has no open proposal is tried once. The
   template is built from the samples (`induction/pattern.py`): what they have in common becomes
   the wording of the pattern, and the numbers become its fields. The LLM writes none of it. It
   says what the samples alone do not show: whether money has moved at all, or the message is a
   one-time password, a failed payment, or a reminder; what kind of transaction it was; which way
   the money went; and which text is a merchant, which a person, and which the bank's own. It
   sees the samples the way an admin does.

Money booked the wrong way is worse than a message nobody can read, so whatever is in doubt
gives no template: an answer that contradicts the wording or itself, an amount that one of the
two template engines would read differently (`1.250.000`), a pattern outside the RE2 subset both
of them run, or one that does not read its own samples. What is left goes out with three
invented messages as fixtures. The proposal, its provenance, and the `template.proposed` event
are one transaction. Nothing is published here: an admin tests, edits, and signs it.

The engines are core's and the phone's; here is only a port of them. Both are tested with
`testdata/template-proposal-vectors.json`, which holds proposals made by this code. A test fails
when it is out of date; `uv run python -m tests.induction.engine_vectors` writes it again.

A format that gave no template is tried again once twice as many devices sent it, and a rejected
one is left alone for 30 days. While the LLM is away the formats wait, and none is refused.
`template_proposals_total{outcome}` counts what came of each.

A skeleton belongs to an HMAC of the device id, not of the user id, so `user.deleted` cannot
find it. It expires after `SF_AI_SKELETON_RETENTION_DAYS`. A bank that greets its customers by
name in every message never gets a skeleton through the gate, and needs its template written by
hand.

## Events (`ai-worker`)

RabbitMQ topic exchange `sf.events`, CloudEvents 1.0 in structured JSON (§10.3). `data` is
the protojson form of a message in
[`events.proto`](../../proto/smartfinance/events/v1/events.proto): `lowerCamelCase` names,
enum names such as `DIRECTION_DEBIT`, bytes in base64.

| Routing key | Direction | Queue | Message |
|-------------|-----------|-------|---------|
| `classify.job.requested` | in | `ai.classify.jobs` | `ClassifyJobRequested`, at most 500 items; `allow_llm` is core's decision, false when absent |
| `feedback.submitted` | in | `ai.feedback` | `FeedbackSubmitted` |
| `user.deleted` | in | `ai.user_deleted` | `UserDeleted` |
| `classify.job.completed` | out | `core.classify.results` | `ClassifyJobCompleted`, same order as the items |
| `dictionary.updated` | out | `core.dictionary.updated` | `DictionaryUpdated` |
| `template.proposed` | out | `core.template.proposed` | `TemplateProposed` |

Both services declare all six queues, so the layout has to match core's
`infrastructure/rabbitmq/topology.go`; a test compares the two.

A failed event waits in `<queue>.retry.10s`, `.1m`, `.10m` and `.10m` again, with the number
of failures in the `x-attempt` header, then moves to `<queue>.dlq`. An event that can never
succeed goes there at once. Alert on DLQ depth > 0.

Delivery is at least once, the effect is exactly once. One transaction holds the mark in
`processed_events`, what the event changed, and the events it caused, in `outbox_events`.
A crash before the commit leaves nothing behind and the redelivery starts over; after it,
the redelivery is skipped. A relay in the worker publishes the outbox every 500 ms with
publisher confirms. While the broker is away events wait and lose no attempt; one that is
refused five times stays in the table as `failed`. Alert on `outbox_lag_seconds`.

`user.deleted` erases the votes of a contributor, and any vote of theirs that is still in a
queue at that moment is refused when it arrives.

## PII gate

The device scrubs a text before it sends it, and core-api scrubs it again. `privacy/pii_gate.py`
assumes both can be wrong (INV-2, FR-030). It **blocks and never repairs**, because a hit means a
scrubber is broken and a quiet repair would hide that:

| the text was for | when it holds personal data |
|---|---|
| `Classify`, `classify.job.requested` | the item comes back uncategorized with `pii_gate_blocked`; the rest of its batch is classified. Nothing is cached, learned, or logged |
| `feedback.submitted` | the vote is ignored |
| `SemanticSearch`, `InterpretLedgerQuery`, `Answer` | `INVALID_ARGUMENT`, which names the kinds found and never the text |
| `ResolveVoiceLabel` | redacted, not refused: speech is transcribed here, so nobody could scrub it earlier |
| `SubmitSkeletons` | the skeleton is dropped and counted in `rejected_pii`; see [Unknown message formats](#unknown-message-formats) |
| `RejectProposal` | the proposal is closed, and the reason is not kept |

It finds card numbers, IBANs, phone and account numbers, e-mail addresses, any number of ten
digits or more, and a name where the scrubbers mask one (`به نام …`, or a known given name after
`انتقال به …`). Digits of every script count, whatever stands between them. Amounts, dates, and
numbers of up to nine digits pass; `redact` then replaces those of six and more.

Every hit counts in `pii_gate_hits_total{stage,kind}` and logs the kinds. Anything but 0 outside
`stage="voice"` and `stage="skeleton"` is a bug in a scrubber. `tests/data/pii_redteam.txt` lists the strings it has to
stop, and `tests/integration/test_pii_storage.py` sends each one through every RPC and event and
then looks for it in the tables, Redis, the prompts, and the log (SC-005).

## Classification call log

`ai.classification_log` has one row per item classified by either role, kept for 30 days (§9.1):
the input after the PII gate (`merchant_text`, `merchant_key`, direction, amount bucket, bank,
type, channel, locale), and the answer with its provenance (`decision`, `level`, `category_id`,
`confidence`, `model_id`, `prompt_version`). An item the gate blocked has no row. The retention
purge in `ai-worker` deletes old rows.

A row has no item, request, job, or trace id, and `logged_at` is cut to the hour, so rows
cannot be joined back into one person's spending. That also leaves nothing for `user.deleted`
to erase. To look at a call by its trace, use the logs and the trace instead.

Three smaller tables hold what else the [quality dashboard](#quality-dashboard) needs:
`ai.classify_calls` (how long an RPC took), `ai.llm_calls` (tokens and cost), and
`ai.feedback_outcomes` (an answer was confirmed or corrected). They follow the same rules. The
duration is not a column of `classification_log`, because a value that all answers of one
request share would work as the id of that request.

Logging is best effort and never touches a request: each process buffers rows in memory and
writes them every `SF_AI_CALL_LOG_FLUSH_S`, and once more on shutdown. A crash loses up to one
interval. Rows that do not fit in the buffer, or whose write fails, are dropped and counted
in `classification_log_entries_total{outcome="dropped"}`. Evals and other offline commands write
nothing.

## Operating report

`report` reads the call log back and prints what the service actually answered, which is
the only place the real level mix shows up: a dataset cannot say how often the LLM gets
reached once the cache has warmed up on real merchants.

```bash
uv run smartfinance-ai report --days 7 --max-llm-share 0.10
```

| Metric | Means |
|--------|-------|
| `llm_share` | share answered by the LLM level. FS target < 10%; `make eval` measures this on a dataset, which is an upper bound, and this is what happened |
| `auto_rate` | share auto-accepted, so shown without the user confirming |
| `suggest_rate` | share shown as a suggestion to confirm |
| `uncategorized_rate` | share shown with no category at all |
| `by_level` | items, share, and mean confidence per level, most used first |

There is no accuracy here, and there cannot be: the log holds no ground truth, so only the
rates that need no labels are computed. Names match `make eval`'s where they mean the same
thing, so the two can be read side by side. Per level, `mean_confidence` covers the items
that level answered and that were shown; uncategorized items are left out, since their
confidence belongs to a candidate that lost.

The window is whole hours, ending at the last complete one, because `logged_at` is cut to
the hour and the current one is still being written. `--max-llm-share` and
`--max-uncategorized-rate` exit 1 when a rate is above them, for a cron alert. A window
with no rows checks nothing and exits 0: a fresh deployment and a writer that stopped look
the same from here, and the writer has its own metric
(`classification_log_entries_total{outcome="dropped"}`). `--report <file>` writes the
whole thing as JSON.

## Quality dashboard

`QualityService.GetQualityStats` gives core-api's admin surface the numbers of the last 24 hours,
7 days, or 30 days (018). Aggregates only (INV-9). Shares are basis points that add up to exactly
10,000. The hour a window starts in counts as a whole, and so does the current one.

| Field | Means |
|-------|-------|
| `levels`, `llm_share_bp` | share of the predictions each level answered; `LEVEL_NONE` is what no level did |
| `offline_resolved_bp` | answered by the cache, the dictionary, or retrieval |
| `buckets` | share by calibrated confidence: from 95%, from 80 to 95%, below 80% |
| `p95_latency_ms` | of the `Classify` RPC. Backfill jobs are not in it, nobody waits for them |
| `llm_cost_usd_cents` | of every LLM answer, whatever it was for. 0 until `SF_AI_LLM_INPUT_USD_PER_1K` and `_OUTPUT_USD_PER_1K` are set |
| `calibrated_accuracy_bp` | answers users confirmed, among those they confirmed or corrected. 0 means not measured: while nobody confirms anything, corrections alone say nothing |
| `healthy` | false while a gate fails: the accuracy is below `SF_AI_QUALITY_MIN_ACCURACY` over at least 30 judged answers, or a rate is above its `SF_AI_QUALITY_MAX_*`. The log line `quality gate failing` names the gate |

`healthy = false` is about the answers, not about the service being up. Without a database the RPC
is `UNAVAILABLE`, since nothing is logged.

## Drift

`drift` compares two back-to-back call-log windows and says whether the cascade has
started behaving differently.

```bash
uv run smartfinance-ai drift --days 7 --baseline-days 7 --max-psi 0.25
```

| Reported | Means |
|----------|-------|
| `level_mix_psi` | how far the level mix moved. The dictionary losing share to the LLM is the expensive direction; the LLM losing *all* of its share usually means it is down or out of budget, not that it got cheap |
| `llm_share`, `auto_rate`, `suggest_rate`, `uncategorized_rate` | each window's rate and the signed change |
| mean confidence per level | a level answering with less conviction than it used to, which pushes items below `t_auto` into suggestions before any rate visibly moves |

The level mix is scored with the population stability index,
`Σ (recent − baseline) × ln(recent / baseline)` over shares. Read it conventionally —
a rule of thumb, not a result: below 0.1 nothing moved, 0.1 to 0.25 is worth a look,
above 0.25 is a real shift. A level missing from one window has its share floored
instead of dropped, so a level that disappears scores high rather than dividing by
zero.

The baseline window sits immediately before the recent one, not across all 30 days, so
two equal windows compare like with like. Seven against seven is the default because it
keeps the weekday mix: one day against four weeks would report every Saturday as drift.

Both windows need `--min-items` (500 by default) or nothing is checked and the command
exits 0: PSI over five levels on a handful of items reports sampling noise as drift. The
PSI is still printed, so a thin window can be looked at. `--max-psi`,
`--max-llm-share-increase`, and `--max-uncategorized-increase` exit 1 when exceeded, for
a cron alert; all three watch increases only, since the LLM answering less, or fewer
items left uncategorized, needs no alarm.

**This is not a Prometheus metric on purpose.** `classify_predictions_total` already
carries `level` and `decision`, so PromQL compares an hour against the same hour last
week better than a recomputed gauge would, and one definition of drift is worth more
than two that disagree. Use PromQL for live alerting. This command covers what PromQL
cannot: the full 30 days the log retains, across restarts and past metrics retention,
with the per-level mean confidence a counter does not hold.

## Labeling queue

The golden set is hand-written, so it only holds merchants somebody thought of.
`label-queue` builds the next labeling batch out of the merchants real users actually
sent — including the formats nobody predicted, which is exactly what the eval is blind
to.

```bash
uv run smartfinance-ai label-queue --out evals/datasets/queue.jsonl --days 30
```

The unit is the merchant key, not the item: the dictionary, the cache, and the retrieval
index all key on it, so one label fixes every future occurrence at once. Ranking is by
reason first and frequency second, so a long tail of one-offs never pushes out something
seen a thousand times:

| Reason | Why it is worth labeling | Tag |
|--------|--------------------------|-----|
| 1. uncategorized | the cascade had no answer at all, a coverage gap | `uncategorized` |
| 2. llm | answered, but paying for tokens every time; a label makes it a dictionary entry and serves the < 10% LLM target | `llm` |
| 3. suggest | answered below `t_auto`, so the user confirms it by hand | `suggest` |

A dictionary or cache auto-accept is already known and free, so it is never queued.

Output is the eval dataset's own JSON Lines shape with `expected` left empty: labeling
means filling that one field in and appending the file to `evals/datasets/`.
`load_dataset` refuses an empty or unknown label, so a half-labeled file cannot quietly
become an eval. Rows also carry `occurrences`, `cascade_said`, and
`cascade_confidence` as context.

`--exclude` (the golden set by default) drops merchants already labeled, matched by
merchant key so a spelling variant counts as covered; a path that does not exist is an
error rather than a silent re-queue of everything. `--min-occurrences` (2) holds back
one-offs and `--limit` (200) caps the batch — when the window had more behind the limit,
the command says so on stderr rather than truncating quietly.

Two limits to keep in mind:

- **`occurrences` counts rows, not people.** The call log carries no contributor, by
  design, so a merchant seen fifty times may be one person's daily coffee. This is not
  the k-anonymity `SF_AI_PROMOTION_K` enforces before a merchant is promoted from
  feedback, and must not be read as one.
- **`cascade_said` anchors the labeller.** It is a separate field from `expected` for
  that reason: fill `expected` in from the merchant text, then use `cascade_said` to see
  whether the service agreed.

## Logs and error reports

One JSON object per line on stdout, with the fields core-api writes too
([contract](../../specs/001-repo-foundations/contracts/README.md)): `time`, `level`
(`DEBUG`, `INFO`, `WARN`, `ERROR`), `service` (`ai-api`, `ai-worker`, `ai-migrate`), `env`,
`msg`, then `request_id` and `trace_id` inside a request, `logger`, the fields the caller
passed as `extra=`, and `exc`. The request id is core-api's `x-request-id`, so one search
finds a request in both services.

Do not log merchant text, prompts, or answers; log ids, counts, and labels. As a second
line of defence every line is masked before it is written (`privacy/masking.py`): card
numbers, IBANs, and mobile numbers by the rules both services share
(`testdata/pii-redaction-vectors.json`), crypto addresses and credentials completely, and
fields named like content (`merchant_text`, `prompt`, `request_body`, ...) whatever they hold.

With `SENTRY_DSN` set, what is logged at ERROR and any uncaught exception is reported to
Sentry, tagged with `service` and `request_id`. A report has the exception and the stack. It
has no request data, local variables, breadcrumbs, or host name, and its text is masked like
a log line. Without a DSN nothing is sent and the start-up log says so.

## Tracing

OpenTelemetry spans, exported over OTLP to the collector (§13). `serve` and `worker` install
the SDK; other commands do not.

| Span | Kind | Where | Holds |
|------|------|-------|-------|
| `smartfinance.ai.v1.<Service>/<Rpc>` | server | every unary RPC but health | `rpc.grpc.status_code`, `smartfinance.request_id` |
| `worker.event` | consumer | every delivery | event type and id, `worker.attempts`, `worker.outcome` |
| `worker.publish` | producer | every output event | event type and id |
| `cascade.classify` | internal | one batch | items, answers per level |
| `cascade.level` | internal | one level, one batch | level, items, answers; failed on a timeout or error |
| `llm.complete` | internal | one gateway call | `llm.coalesced`, provider, model, tokens |
| `llm.provider.call` | client | one attempt on one provider | provider, model, attempt, `llm.retryable` |

`traceparent` comes in through gRPC metadata and through the CloudEvents envelope, or the
AMQP header if the envelope has none. Output events carry a `traceparent` pointing at the
`worker.event` span, in both places. A retried event starts a new `worker.event` span in the
same trace, since its body keeps the original context.

Spans never hold merchant text, prompts, answers, or exception messages. A failure is
`error.type` plus an error status; the log line beside it has the same `trace_id`, which
JSON logs carry whenever a span is active, with or without an endpoint.

## Configuration

Environment variables, prefix `SF_AI_`. A local `.env` file is read if present (git-ignored).

| Variable | Default | Values |
|----------|---------|--------|
| `SF_AI_ENVIRONMENT` | `local` | `local`, `ci`, `staging`, `production` (`prod` still works) |
| `SF_AI_LOG_LEVEL` | `INFO` | `DEBUG` … `CRITICAL` |
| `SF_AI_LOG_FORMAT` | `json` | `json`, `console` |
| `SF_AI_GRPC_HOST` | `0.0.0.0` | |
| `SF_AI_GRPC_PORT` | `50051` | 1–65535 |
| `SF_AI_METRICS_PORT` | `9100` | Prometheus `/metrics`, listed in [`docs/ops/observability.md`](../../docs/ops/observability.md#ai-service); 0 turns it off |
| `SF_AI_HEALTH_PORT` | `8081` | `/healthz` and `/readyz` of `serve`; 0 turns it off |
| `SENTRY_DSN` | unset | error tracker; unset or empty reports nothing. `SF_AI_SENTRY_DSN` wins over it |
| `SF_AI_OTLP_ENDPOINT` | unset | OTLP/gRPC collector, e.g. `http://otel-collector:4317`; unset exports no traces |
| `SF_AI_TRACE_SAMPLE_RATIO` | `1.0` | share of new traces kept; a trace started upstream keeps the upstream decision |
| `SF_AI_T_AUTO` | `0.90` | calibrated confidence to auto-accept |
| `SF_AI_T_SUGGEST` | `0.55` | calibrated confidence to suggest; below is uncategorized |
| `SF_AI_MAX_BATCH_ITEMS` | `50` | items per Classify call |
| `SF_AI_LEVEL_TIMEOUT_S` | `6.0` | per cascade level; a slow level is skipped. Keep it at least 2 s below core-api's `CLASSIFY_TIMEOUT` (8 s) |
| `SF_AI_VOICE_TIMEOUT_S` | `22.0` | one voice call in total: recognition, its fallback model, the LLM and its retries. Keep it at least 2 s below core-api's `VoiceTimeout` (25 s) |
| `SF_AI_DICTIONARY_CONFIDENCE` | `0.97` | confidence of a dictionary hit |
| `SF_AI_PROMOTION_K` | `5` | distinct contributors needed to promote a merchant |
| `SF_AI_PROMOTION_MIN_AGREEMENT` | `0.8` | their share of everyone who voted on it |
| `SF_AI_VOTE_RETENTION_DAYS` | `180` | votes older than this are deleted |
| `SF_AI_QUALITY_MIN_ACCURACY` | `0.9` | below it the quality dashboard shows the service as unhealthy (QA-5) |
| `SF_AI_QUALITY_MAX_LLM_SHARE` / `SF_AI_QUALITY_MAX_UNCATEGORIZED_RATE` | unset | the same above one of these rates |
| `SF_AI_POSTGRES_DSN` | unset | durable dictionary, votes, skeletons, pgvector index, call log; unset keeps them in memory, with no call log. The runtime login: role `sf_ai_app`, DML only |
| `SF_AI_MIGRATE_POSTGRES_DSN` | unset | schema owner login (role `sf_ai`) used only by `migrate`; unset falls back to `SF_AI_POSTGRES_DSN` with a warning |
| `SF_AI_REQUIRE_DML_ONLY_ROLE` | `true` | the service refuses to start when `SF_AI_POSTGRES_DSN` could run DDL (superuser, CREATEDB, CREATEROLE, CREATE on the database or any schema); `false` only for a throwaway single-login database |
| `SF_AI_REDIS_URL` | unset | prediction cache shared across replicas |
| `SF_AI_DICTIONARY_REFRESH_S` | `5` | how often `ai-api` picks up dictionary changes |
| `SF_AI_RABBITMQ_URL` | unset | required by `worker` |
| `SF_AI_WORKER_PREFETCH` | `8` | messages in flight per queue |
| `SF_AI_WORKER_TIMEOUT_S` | `60` | per cascade level on backfill jobs |
| `SF_AI_SKELETON_RETENTION_DAYS` | `90` | masked skeletons older than this are deleted |
| `SF_AI_INDUCTION_MIN_DEVICES` | `3` | devices that have to send a message format before an admin sees samples of it, or a template is proposed for it; at least 3 |
| `SF_AI_INDUCTION_INTERVAL_S` | `300` | how often `ai-worker` looks for formats to propose a template for |
| `SF_AI_ASSISTANT_MIN_SCORE` | `0` | how close a question must be to an article to be in scope |
| `SF_AI_ASSISTANT_TIMEOUT_S` | `4.0` | LLM time for one help answer, retries included; past it the closest article is the answer. Below core-api's 5 s |
| `SF_AI_SEARCH_TIMEOUT_S` | `4.0` | LLM time for one question about the ledger, retries included; past it the closest categories are the answer. Below core-api's 5 s |
| `SF_AI_CALIBRATION_FILE` | unset | fitted calibrators from `calibrate`; unset uses conservative priors |
| `SF_AI_LLM_FEW_SHOT_K` | `3` | labeled merchants shown per item as evidence (RAG); 0 turns it off |
| `SF_AI_CACHE_NAMESPACE` | `v1` | bump to invalidate all cached predictions |
| `SF_AI_CACHE_TTL_S` | `604800` | cached prediction lifetime |
| `SF_AI_CACHE_MAX_ENTRIES` | `100000` | per-process LRU bound |
| `SF_AI_RETRIEVAL_ENABLED` | `true` | turn the retrieval level off |
| `SF_AI_EMBEDDING_MODEL_DIR` | `.models/multilingual-e5-small` | model files; `/models/multilingual-e5-small` in the image |
| `SF_AI_EMBEDDING_HUB_URL` | `https://huggingface.co` | where `download-model` fetches from, e.g. `https://hf-mirror.com` |
| `SF_AI_EMBEDDING_THREADS` | `1` | ONNX Runtime intra-op threads per replica |
| `SF_AI_RETRIEVAL_K` | `5` | neighbours that vote |
| `SF_AI_RETRIEVAL_LABEL_ANCHORS` | `true` | also index taxonomy labels, not only seed merchants |
| `SF_AI_LLM_BASE_URL` | unset | OpenAI-compatible endpoint; unset disables the LLM |
| `SF_AI_LLM_API_KEY` | unset | secret |
| `SF_AI_LLM_MODEL` | | model name at that endpoint |
| `SF_AI_LLM_FALLBACK_BASE_URL` / `_API_KEY` / `_MODEL` | unset | e.g. self-hosted Ollama/vLLM |
| `SF_AI_LLM_ORDER` | `["primary","fallback"]` | the order providers are tried in; a provider left out gets no traffic |
| `SF_AI_LLM_TIMEOUT_S` | `4.0` | per provider call; below the level timeout |
| `SF_AI_LLM_MAX_RETRIES` | `1` | extra attempts on retryable errors |
| `SF_AI_LLM_DAILY_TOKEN_BUDGET` | `2000000` | per replica, UTC day; 0 disables the LLM |
| `SF_AI_LLM_BREAKER_FAILURES` / `_OPEN_S` | `5` / `30` | circuit breaker |
| `SF_AI_LLM_INPUT_USD_PER_1K` / `_OUTPUT_USD_PER_1K` | `0` | primary provider's price, for `llm_cost_usd_cents_total` |
| `SF_AI_LLM_BATCH_SIZE` | `10` | distinct merchants per LLM call |
| `SF_AI_CALL_LOG_ENABLED` | `true` | log classification calls; needs Postgres. Without it the quality dashboard has only the accuracy |
| `SF_AI_CALL_LOG_RETENTION_DAYS` | `30` | rows older than this are deleted, even with the log turned off |
| `SF_AI_CALL_LOG_FLUSH_S` | `5` | how often each process writes what it buffered |
| `SF_AI_CALL_LOG_MAX_BUFFERED` | `10000` | rows waiting per process; beyond this they are dropped and counted |
| `SF_AI_RUNTIME_CONFIG_FILE` | unset | TOML overriding thresholds and routing without a restart |
| `SF_AI_RUNTIME_CONFIG_REFRESH_S` | `5` | how often that file is checked |

## Changing thresholds and routing without a restart

Point `SF_AI_RUNTIME_CONFIG_FILE` at a TOML file, in production a mounted ConfigMap. Both roles
poll it. Keys are environment variable names without `SF_AI_`, lowercase:

```toml
t_auto = 0.92
t_suggest = 0.6

llm_order = ["fallback", "primary"]   # [] turns the LLM off
llm_timeout_s = 3.0
llm_max_retries = 1
llm_base_url = "https://llm.example/v1"
llm_model = "model-b"
llm_fallback_base_url = "http://ollama:11434/v1"
llm_fallback_model = "llama3.1:8b"
llm_input_usd_per_1k = 0.1
llm_output_usd_per_1k = 0.4
```

Those are the only keys allowed. Any other key rejects the whole file, and so does a value
that fails validation. Validate one first with `SF_AI_RUNTIME_CONFIG_FILE=<file> smartfinance-ai
check-config`, which prints the effective configuration.

| When | What happens |
|------|--------------|
| A change is valid | Applies to batches and LLM calls that start after it. Calls in flight finish on the old route. |
| The file is invalid or missing, while running | The last good configuration stays. Logged once, counted in `runtime_config_reloads_total{outcome="rejected"}`. Alert on it. |
| The file is invalid or missing, at startup | The process exits, so a bad ConfigMap halts a rollout instead of running on defaults. |
| A key is removed | That setting goes back to its environment value. |
| A provider's URL or model changes | It gets a new connection and a closed circuit breaker. A change of model also invalidates the prediction cache. |
| Only the order changes, or a provider is drained | Connections, breakers, and the prediction cache stay. |

API keys stay in the environment. A key belongs to its provider name, so pointing
`llm_base_url` at another host sends `SF_AI_LLM_API_KEY` there. `cascade_threshold{kind}` shows
what each replica is deciding by. The two price keys apply to the primary provider only.

## Layout

```
src/smartfinance_ai/
  __main__.py     CLI: one image, one subcommand per role
  config.py       all settings (SF_AI_*)
  runtime_config.py  thresholds and LLM routing reloaded from a file, without a restart
  llm/            LLM gateway: OpenAI-compatible adapter, routing, retries,
                  circuit breaker, daily token budget, request coalescing (ADR-0010)
  log.py          JSON logging for Loki, masked
  health_http.py  /healthz and /readyz on the internal port
  observability/  Prometheus metrics (predictions per level, PII hits, tokens, cost, worker events),
                  OpenTelemetry spans, Sentry reports, the request id of the current call
  normalization/  Persian text normalization, merchant keys (join key of all knowledge)
  knowledge/      taxonomy (ADR-0009), merchant dictionary + curated seed, served as deltas
  induction/      unknown SMS formats: gate for masked skeletons, clustering, and proposals of
                  templates that are built from the samples and linted for RE2 (§7.5)
  learning/       user feedback: votes, k-anonymous promotion, demotion, revert (§7.4)
  pipeline/       cascade orchestrator + levels: cache, dictionary, retrieval, LLM; calibration
  retrieval/      CPU sentence embeddings (ONNX Runtime), vector index, pinned model download
  prompts/        versioned prompts (<id>.v<major>.toml), recorded on every prediction
  quality/        what production actually answered, read back from the call log: rates
                  per window, the admin's dashboard, drift between two windows, the next
                  labeling batch
  rag/            help assistant: answers from product docs with citations, or refuses
  search/         semantic search over the labeled catalog, questions about the ledger to filters;
                  never sees the ledger
  server/         gRPC servicers, proto<->domain conversion, composition root
  workers/        ai-worker: RabbitMQ topology, event contract, retries, DLQ, idempotent handlers,
                  transactional outbox and its relay
  storage/        Postgres (schema `ai`, pgvector HNSW, call log) and Redis; SQL migrations
  privacy/        PII gate that blocks texts with personal data (INV-2), redaction of the numbers
                  it lets through, masking of log lines and error reports
src/smartfinance/         generated from ../../proto (make proto), committed, never hand-edited
tests/
evals/            datasets, gates, and how to run evals (evals/README.md)
```

## CI

[`.github/workflows/ai-service.yml`](../../.github/workflows/ai-service.yml) runs on
changes to `services/ai/**` or `proto/**`:

| Job | Gate |
|-----|------|
| check | ruff, mypy --strict, pytest, coverage >= 80%, deep property tests (normalizer, PII gate) |
| contract | `buf lint`, `buf breaking` vs main, generated code up to date |
| eval | classification vs `evals/gates.offline.json`, semantic search, ledger search, help assistant retrieval |
| integration | `tests/integration` against real Postgres + pgvector, Redis, RabbitMQ |
| image | multi-stage build, runs as non-root (uid 10001) |

`check` and `eval` restore the embedding model from the Actions cache (keyed on
`retrieval/model.py`) and run `make model`, so tests and gates use the real model.

## Test coverage

`make test` writes three reports from one run: the terminal table, `htmlcov/index.html`
to read a module line by line, and `coverage.xml` for Codecov. Branch coverage is on, so
a half-taken `if` counts as a miss. The run fails below `COV_MIN`, 80% by default
(`make test COV_MIN=90` to hold a higher bar); it stands at 87.8%.

CI publishes all three. The `check` job puts a per-file table in the run summary and
`htmlcov/` in the `coverage-html` artifact, so the report is readable without installing
anything, and uploads the XML to Codecov under the `unit` flag. The `integration` job
measures its own run and uploads it under the `integration` flag, so Codecov reports the
union of the two rather than either half. `CODECOV_TOKEN` is handed to the upload step
alone rather than to a job-level `env`, so the steps that run test code and fetch the
model never see it; until that repository secret is added the upload reports and is
ignored (`fail_ci_if_error: false`), and the summary and artifact do not depend on it.

### What the unit run does not cover, and why

These sit below 80% on `make test` alone, with no services and no embedding model. Each
is covered somewhere else rather than untested:

| Module | Unit | Covered instead by |
|--------|-----:|--------------------|
| `storage/postgres.py` | 35% | `tests/integration/test_storage.py`, `test_call_log.py`, `test_admin.py`: real SQL against Postgres + pgvector, including the call-log aggregations `report`, `drift`, and `label-queue` read through |
| `workers/app.py` | 35% | `tests/integration/test_worker.py`: the `ai-worker` composition root and the RabbitMQ topology it declares |
| `evals/runner.py` | 38% | the `eval` job, where `make eval` drives it across `evals/datasets` |
| `storage/database.py` | 40% | `tests/integration`: a psycopg pool needs a server to pool connections to |
| `retrieval/embedding.py` | 56% | `tests/retrieval/test_embedding.py`, skipped until `make model` fetches the 118 MB ONNX export. CI's `check` job does fetch it, so CI measures this higher than a bare local run |
| `__main__.py` | 63% | `make e2e`: `serve`, `worker`, and `migrate` are process entry points, not functions a unit test can call |
| `storage/redis_cache.py` | 65% | `tests/integration/test_storage.py` against a real Redis |
| `server/app.py` | 65% | `make e2e` (`scripts/e2e_smoke.py`): `serve()` is port binding, SIGTERM, and the 5 s drain, which need a live process to observe |
| `workers/consumer.py` | 75% | `tests/integration/test_worker.py`: the retry ladder and the DLQ need a real broker to redeliver |
| `__init__.py` | 67% | nothing, and it does not need it: two lines of `PackageNotFoundError` fallback for an uninstalled source tree |

One rule produces that whole list: where behaviour *is* a socket, a signal, or a process
boundary, it is tested against the real thing in `integration` or `e2e` instead of being
mocked here, because a mock of those proves only that the mock was called. Coverage is
read per layer for the same reason - a single repository-wide number would average the
cascade together with a connection pool.

Where the decisions actually live, the unit run is strict: all 44 modules across
`pipeline/`, `quality/`, `privacy/`, `normalization/`, `knowledge/`, `learning/`,
`induction/`, `llm/`, `rag/`, `search/`, and `observability/` are at 87% or better, and
24 of them are at 100%.

## Branches

`sprint1/Ai/<type>/<feature-name>`, one feature per branch. `<type>` is one of
`feat`, `test`, `fix`, `chore`, `docs`, `refactor`.
