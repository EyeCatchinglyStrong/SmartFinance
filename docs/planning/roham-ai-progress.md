# Roham's AI Work vs Sprint 1 AI Tasks

> Sections 1 to 5 are a snapshot from 2026-11-06 and stay as history. What became of them is in section 0.

## 0. Status on 2027-01-02

The stack described below was merged in November, and of the 37 tasks in section 2 only 007/T005 is open. Of
all 60 tasks tagged `[ai]` in `specs/`, 58 are done. The other two need something from outside, and so does
one that is ticked:

| Open | What is missing |
|---|---|
| 007/T005, golden set | The 337 rows and the labeling rules are there. A second person has to label them without looking at the first labels, and the agreement has to be recorded |
| 007/T004, merchant list (ticked) | It has 709 businesses now. Two teammates have to read it, and that has to be recorded |
| 022/T034, voice in CI | A recording that goes through the real speech provider. Our package with the provider includes no speech credit |

What the [plan of 16 December](sprint-plan-2026-12-16.md) asked for, and where it is:

| Item | Pull request |
|---|---|
| N-20, TD-008: enough time for the hosted LLM | #1015, #942 and #1047 in core, #1031 for the evals with the real LLM |
| N-21, 018/T007, T018, T019: take in skeletons and group them by format | #1035, #1038 on the phone |
| 018/T020: propose parser templates | #1040, #1041, #1036 in core |
| N-22, 018/T023: quality figures for the admin portal | #1044 |
| 007/T042, T043, T045: questions about the ledger | #1032, #1033 in core |
| 007/T003: synonyms | #1030 |
| 007/T006, T013, 001/T082, T085: privacy gate, masked logs | #1029, #1023 |
| 007/T025, 003/T031, 017/T010: outbox, events from core, deleting a user | #1022 |
| 003/T032: one login for migrations, one for the service | #907 |
| 001/T060, T061, T064, T065, 002/T006: diagnostics, readiness, health check | #1023, #893 |
| 007/T016: 80% coverage in each package | #1046 |
| 003/T027: storage tests on a real Postgres | #1045 |
| 020/T004, T016: metrics, profile and speed-up | #1042, #1052 |
| 007/T010: the full merchant list on the phone | #1051, #1050 |
| 001/T095: semgrep | #1049 |
| 007/T049: [how the cascade works](../ai/cascade.md) | #1048 |
| 022: voice-to-label | #1014, #1016 in core, #1017 in the app |

Not started: 023, voice quick entry (N-25, a stretch goal).

What the AI service offers and nobody uses yet, or needs from elsewhere:

| Gap | Where |
|---|---|
| The help assistant (`KnowledgeService.Answer`) cannot be reached. `openapi.yaml` has no path for it | contract, core |
| Core has no client for the admin calls, and its `QualityStats` has other fields than the proto. The admin portal shows no AI figures | core (018) |
| The app sends a vote for a correction and none for a confirmation, so the measured accuracy stays at 0 | contract, core, app |
| After an outage of the AI the app never asks again. `prediction_applier.dart` takes a transaction off the queue also when the answer was "none", and the response has no way to say "the AI did not answer" | contract, app |
| The phone does not fetch updates of the merchant dictionary, and builds its merchant keys differently from the service | app (007/T029) |
| No parser template has a `category_hint`, so that level never answers | catalog |
| Codecov refuses the coverage reports until a repository admin adds the secret `CODECOV_TOKEN` | repository settings |
| Prometheus does not scrape `core-worker:9090` | compose |

Snapshot: 2026-11-06. Source: Roham's 28 open PRs **#2–#29**, a stack where each PR targets the previous one's branch. The top of the stack, `sprint1/Ai/feat/classification-call-log`, contains all of it: ~20k lines, ~70 test files. None of it is merged yet. The stack was branched from `main` **before** PR #30 (docs) merged, so it needs a rebase.

## 1. Summary

Of the **37 `[ai]` tasks** assigned to Roham:

| Status | Tasks | Meaning |
|---|---:|---|
| ✅ Done (needs contract alignment) | **16** | Functionality exists with tests; may need renames or moves to match the shared contracts |
| 🟡 Partial | **15** | Started or a different variant exists; specific gaps listed |
| ⬜ Not started | **6** | Nothing equivalent in the PRs |

Weighted by effort, roughly **60–65% of the AI-service work is done**. The heaviest parts (cascade levels, LLM gateway with budget and breaker, retrieval, calibration, evals, worker with retries/DLQ, feedback promotion, storage) all exist. The remaining work is mostly **contract alignment**, **data volume** (seed merchants, golden set), the **natural-language ledger search**, and **observability glue** (HTTP health, Sentry, shared redaction vectors).

He also built things that are **not in our Sprint 1 task list**: template induction from SMS skeletons (#19), a RAG help assistant with citations (#24), OpenTelemetry tracing (#26), Prometheus metrics (#22), hot-reloadable thresholds (#27), admin RPCs for the vote-conflict queue (#28), and a classification call log (#29). Several of these cover rubric items we had deferred (#51 metrics, part of #59 RAG).

## 2. Task-by-task

| Task | What we asked | Status | Evidence (PR) | Gap |
|---|---|---|---|---|
| 001/T008 | uv project, Python 3.12, src layout | ✅ | #2 | — |
| 001/T009 | ruff, mypy strict, pytest config | ✅ | #2 | Verify rule set matches (`S`, `ASYNC`) |
| 001/T057 | Python stubs from the shared proto | 🟡 | #3 | Stubs come from his own proto, under `src/smartfinance/ai/v1/` instead of `smartfinance_ai/gen/` |
| 001/T060 | Diagnostics/Ping test | ⬜ | — | No Diagnostics service (his server exposes Classifier/Knowledge directly) |
| 001/T061 | gRPC health + HTTP `/healthz` `/readyz` tests | 🟡 | #11 | gRPC health done; no HTTP health endpoints |
| 001/T062 | config tests | ✅ | #2, #27 | Env var names differ from the 001 contract (`AI_DATABASE_URL`, `HEALTH_HTTP_ADDR`) |
| 001/T063 | pydantic-settings config | ✅ | #2 | Same naming alignment |
| 001/T064 | server + Diagnostics servicer, graceful stop | 🟡 | #11 | Server done; Diagnostics/Ping missing |
| 001/T065 | internal HTTP health server | ⬜ | — | — |
| 001/T082 | redaction test on shared vectors | 🟡 | #5 | PII tests exist but not against `testdata/pii-redaction-vectors.json` |
| 001/T085 | JSON log fields + request_id binding test | 🟡 | #2, #26 | Stdlib JSON logging + tracing interceptor; check field names; no Sentry |
| 001/T089 | logging, redact, interceptors, Sentry | 🟡 | #2, #26 | No Sentry; no structlog (stdlib JSON is acceptable if fields match) |
| 001/T091 | coverage gate + HTML | 🟡 | #13, #25 | Eval gates exist; coverage thresholds unclear |
| 001/T095 | semgrep run | ⬜ | — | — |
| 002/T006 | `python -m smartfinance_ai.healthcheck` | ⬜ | — | Needed for the Compose healthcheck |
| 003/T027 | storage integration tests | ✅ | #20, #21 | Schema differs from data-model §4 |
| 003/T031 | ai migrations | 🟡 | #20, #21, #29 | Own SQL runner (`storage/migrations/000N_*.sql`), not golang-migrate; tables differ from data-model §4; vector size depends on model |
| 003/T032 | storage module | ✅ | #20 | Layout differs (`storage/postgres.py`, `redis_cache.py`); fine if the API is equivalent |
| 007/T003 | taxonomy synonyms | 🟡 | #23 | `search_terms_v1.json` exists; must use the shared taxonomy IDs |
| 007/T004 | ≥ 500 seed merchants | 🟡 | #8 | **27** entries today |
| 007/T005 | golden set ≥ 300 + search set ≥ 30 | 🟡 | #12, #23 | Golden **56** lines; search set 72 ✅ |
| 007/T006 | PII gate + red-team | ✅ | #5, #15 | Wire in the shared vector files |
| 007/T007 | embeddings | ✅ | #14 | Uses **multilingual-e5-small** (ONNX, 384-d), not BGE-M3 (1024-d) as planned |
| 007/T008 | LLM gateway (budget, fake) | ✅ | #9, #15, #27 | — |
| 007/T009 | calibration + offline fitter | ✅ | #10, #17 | — |
| 007/T010 | seed CLI + device dictionary export | 🟡 | #8, #18 | Seed loading exists; check export of the device L2 snapshot asset |
| 007/T011 | cascade stages + singleflight | ✅ | #7, #8, #10, #14, #15, #16 | — |
| 007/T012 | classify prompt (versioned) | ✅ | #10, #16 | TOML instead of YAML (fine; update the plan) |
| 007/T013 | Classifier + Knowledge servicers | ✅ | #11, #23 | Built on his proto (service names differ) |
| 007/T014 | eval harness + baseline | ✅ | #12, #17 | — |
| 007/T016 | coverage gates ≥ 80% | 🟡 | #13, #25 | Check thresholds |
| 007/T025 | worker: classify jobs, retries, DLQ, idempotency | ✅ | #21, #29 | Event payload format must match `events.proto` |
| 007/T038 | feedback promotion, user deletion | ✅ | #18, #21, #28 | Plus an admin conflict queue (extra) |
| 007/T042 | Jalali ranges + money phrases | ⬜ | — | Needed for natural-language ledger search |
| 007/T043 | NL ledger search interpreter | 🟡 | #23, #24 | Semantic search over the catalog + RAG help assistant exist; the "query → ledger filter" interpreter does not |
| 007/T045 | search eval + `docs/ai/semantic-search.md` | 🟡 | #23 | Search eval exists; doc missing |
| 007/T049 | `docs/ai/cascade.md` | ⬜ | — | Content is in `services/ai/README.md`; move/expand into the doc |

## 3. Conflicts with what PR #31 sealed

**Resolved 2026-11-07 (team lead decision):** Roham's proto files and embedding model are the source of truth; PR #31 removed its own `classifier`/`knowledge`/`search` protos, uses his exact `proto/buf.yaml`, renamed its placeholder to `DiagnosticsService`, and moved the events proto to a draft (`specs/007-classification-cascade/contracts/events.proto.draft`) until his stack merges. The taxonomy was merged into `catalog/taxonomy/v1.yaml` (his IDs, mockup labels, +3 categories, M01 display groups); his `taxonomy_v1.json` must be regenerated from it (003 T004). The data model now uses `vector(384)` (multilingual-e5-small). The ledger-search RPC and two new fields go into his `KnowledgeService`/`ClassifyRequest` (007 T013). The table below is kept for history.


| Topic | PR #31 (spec-kit) | Roham's PRs | Suggested resolution |
|---|---|---|---|
| gRPC service names | `Classifier`, `Knowledge`, `SearchInterpreter` | `ClassifierService`, `KnowledgeService`, `KnowledgeAdminService` + `types.proto` | **Adopt Roham's proto** (buf-standard names, already implemented and tested), and add the ledger-search RPC to his `KnowledgeService` |
| `ClassifyItem` fields | `merchant_key`, `txn_type` string, `allow_llm` | enums `TransactionType`, `Channel`, `Decision`; no `allow_llm` | Adopt his enums; add `allow_llm` and `merchant_key` as new fields (non-breaking) |
| Taxonomy v1 | was `catalog/taxonomy/v1.yaml`: 14 roots / 55 leaves | `taxonomy_v1.json`: 15 roots / 44 leaves; only 27 of 59 IDs in common | **Merge into one file**: keep M01-matching Persian labels, take his finer splits where useful (e.g. `bills.*`, `food.cafe`), one owner (Roham + Mohammad Y. for labels) |
| Embedding model | BGE-M3, `vector(1024)` | multilingual-e5-small, 384-d | Keep **his** model for Sprint 1 (smaller, CPU-friendly, already evaluated); change data-model §4 to `vector(384)` |
| Migrations tool | golang-migrate SQL as `sf_ai` | own runner, `storage/migrations` | Either is fine for INV-5; pick one in review. Keeping his avoids rework |
| Help assistant (RAG over docs) | not planned; RAG = classification + NL ledger search | built (#24) | Keep it: it directly satisfies rubric #59 ("API for Q&A, answers from project data") |
| CI workflow | 002 `ci.yml` with an `ai` job | `.github/workflows/ai-service.yml` (#13, #25) | Fold his job into 002's `ci.yml` when Mahziar builds it |

## 4. Keep vs change (team lead rule, 2026-11-07)

Rule: where Roham's work breaks a project invariant or architecture rule, it **must change**; where it is a reasonable alternative to what the specs proposed, **his version is the base** and the specs were updated to match.

| Area | Verdict | Why |
|---|---|---|
| gRPC protos (`ClassifierService`, `KnowledgeService`, `KnowledgeAdminService`, `types.proto`) | ✅ Base | buf-standard, implemented, tested; specs now point to them |
| Embedding model multilingual-e5-small (384-d, ONNX, CPU) | ✅ Base | Already evaluated; data model switched to `vector(384)` |
| `ai` tables (`dictionary_entries`, `merchant_embeddings`, `votes`, `conflicts`, `promotion_log`, `classification_log`, skeleton tables) | ✅ Base | Matches architecture §9.1 data classes and retention; data-model §4 rewritten to these |
| `classification_log` stores scrubbed merchant text for 30 days | ✅ Base | Allowed by architecture §9.1; no user/device IDs; the spec's "hash only" rule was stricter than needed and was relaxed |
| Contributor = HMAC hex; k-anonymous promotion; 180-day vote retention | ✅ Base | Matches architecture §7.4/§7.7 |
| Cache in Redis, own SQL migration runner, prompts in TOML, `SF_AI_` env prefix, stubs under `src/smartfinance/ai/v1/` | ✅ Base | Equivalent alternatives; specs updated |
| Template induction, RAG help assistant, admin RPCs, OTel, Prometheus, hot reload | ✅ Keep | Extra scope; helps rubric #51, #59 |
| **Worker publishes to RabbitMQ directly after DB writes** | ⚠ **Change** | Architecture §10.3 requires a transactional outbox on both producers (no dual write). Add `ai.outbox_events` + relay (003 T031, 007 T025) |
| **Single DB login (`SF_AI_POSTGRES_DSN`) for migrations and runtime** | ⚠ **Change** | Least-privilege rule (data-model §1, rubric #58): owner role for migrations, DML-only runtime role (003 T032) |
| Taxonomy JSON | ⚠ **Change (small)** | Regenerate from the merged `catalog/taxonomy/v1.yaml` (+3 categories, mockup labels, display groups) (003 T004) |
| Proto additions for ledger search (`InterpretLedgerQuery`, `allow_llm`, `merchant_key`) | ⚠ **Add** | Non-breaking additions (007 T013) |
| No HTTP health endpoints, no Sentry, PII tests not on shared vectors | ⚠ **Add** | Remaining tasks 001 T061/T065, 002 T006, 001 T082/T089 |

**Mergeability check (2026-11-07)**: a simulated merge of his whole stack into PR #31 has **no conflicts**. After PR #31 merges, his stack rebases cleanly onto `main`.

## 5. Recommended next steps for Roham

1. Rebase the stack on current `main` (after PR #31 merges) and agree the contract changes in §3 with Sadra (Go side) and Mohammad Y. (data model).
2. Merge the stack bottom-up in small reviews (#2 → #29), not as one giant PR.
3. Then the remaining tasks: Diagnostics/HTTP health/healthcheck (001/T060, T061, T064, T065; 002/T006), shared redaction vectors + Sentry (001/T082, T089), seed merchants to ≥ 500 and golden set to ≥ 300 (007/T004, T005), NL ledger search (007/T042, T043, T045), docs (007/T049), semgrep (001/T095).
