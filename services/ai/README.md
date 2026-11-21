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
make check       # lint + typecheck + tests (what CI runs)
make eval        # offline eval on evals/datasets, fails if below evals/gates.offline.json
make fmt         # auto-format
make docker-build                                             # Docker Hub
make docker-build PYTHON_IMAGE=docker.arvancloud.ir/python:3.12-slim   # via mirror
make proto       # regenerate gRPC code after editing ../../proto
```

Run the CLI:

```bash
uv run smartfinance-ai version
uv run smartfinance-ai check-config
uv run smartfinance-ai serve        # gRPC API on :50051 (ai-api role)
```

## gRPC API

Contract: [`proto/smartfinance/ai/v1`](../../proto/README.md).

| Service | RPC |
|---------|-----|
| `smartfinance.ai.v1.ClassifierService` | `Classify` (≤ 50 items) |
| `smartfinance.ai.v1.KnowledgeService` | `GetDictionaryDelta` |
| `grpc.health.v1.Health` | `Check`, `Watch`: use for K8s `grpc` liveness/readiness probes |

On SIGTERM the server reports NOT_SERVING, then drains in-flight calls for 5 s.

## Configuration

Environment variables, prefix `SF_AI_`. A local `.env` file is read if present (git-ignored).

| Variable | Default | Values |
|----------|---------|--------|
| `SF_AI_ENVIRONMENT` | `local` | `local`, `ci`, `staging`, `prod` |
| `SF_AI_LOG_LEVEL` | `INFO` | `DEBUG` … `CRITICAL` |
| `SF_AI_LOG_FORMAT` | `json` | `json`, `console` |
| `SF_AI_GRPC_HOST` | `0.0.0.0` | |
| `SF_AI_GRPC_PORT` | `50051` | 1–65535 |
| `SF_AI_T_AUTO` | `0.90` | calibrated confidence to auto-accept |
| `SF_AI_T_SUGGEST` | `0.55` | calibrated confidence to suggest; below is uncategorized |
| `SF_AI_MAX_BATCH_ITEMS` | `50` | items per Classify call |
| `SF_AI_LEVEL_TIMEOUT_S` | `2.5` | per cascade level; a slow level is skipped |
| `SF_AI_DICTIONARY_CONFIDENCE` | `0.97` | confidence of a dictionary hit |
| `SF_AI_CACHE_NAMESPACE` | `v1` | bump to invalidate all cached predictions |
| `SF_AI_CACHE_TTL_S` | `604800` | cached prediction lifetime |
| `SF_AI_CACHE_MAX_ENTRIES` | `100000` | per-process LRU bound |
| `SF_AI_LLM_BASE_URL` | unset | OpenAI-compatible endpoint; unset disables the LLM |
| `SF_AI_LLM_API_KEY` | unset | secret |
| `SF_AI_LLM_MODEL` | | model name at that endpoint |
| `SF_AI_LLM_FALLBACK_BASE_URL` / `_API_KEY` / `_MODEL` | unset | e.g. self-hosted Ollama/vLLM |
| `SF_AI_LLM_TIMEOUT_S` | `2.0` | per provider call |
| `SF_AI_LLM_MAX_RETRIES` | `1` | extra attempts on retryable errors |
| `SF_AI_LLM_DAILY_TOKEN_BUDGET` | `2000000` | per replica, UTC day; 0 disables the LLM |
| `SF_AI_LLM_BREAKER_FAILURES` / `_OPEN_S` | `5` / `30` | circuit breaker |
| `SF_AI_LLM_BATCH_SIZE` | `10` | distinct merchants per LLM call |

## Layout

```
src/smartfinance_ai/
  __main__.py     CLI: one image, one subcommand per role
  config.py       all settings (SF_AI_*)
  llm/            LLM gateway: OpenAI-compatible adapter, routing, retries,
                  circuit breaker, daily token budget, request coalescing (ADR-0010)
  log.py          JSON logging for Loki
  normalization/  Persian text normalization, merchant keys (join key of all knowledge)
  knowledge/      taxonomy (ADR-0009), merchant dictionary + curated seed, served as deltas
  pipeline/       cascade orchestrator + levels: cache, dictionary, LLM; calibration
  prompts/        versioned prompts (<id>.v<major>.toml), recorded on every prediction
  server/         gRPC servicers, proto<->domain conversion, composition root
  privacy/        PII gate: redacts cards, IBANs, phones, e-mails, digit runs (INV-2)
src/smartfinance/ai/v1/   generated from ../../proto (make proto), committed, never hand-edited
tests/
evals/            datasets, gates, and how to run evals (evals/README.md)
```

Packages planned in `docs/architecture` §8.3 (`pipeline/`, `normalization/`,
`privacy/`, `knowledge/`, `llm/`, …) are added by their own feature branches.

## CI

[`.github/workflows/ai-service.yml`](../../.github/workflows/ai-service.yml) runs on
changes to `services/ai/**` or `proto/**`:

| Job | Gate |
|-----|------|
| check | ruff, mypy --strict, pytest, deep property tests (normalizer, PII gate) |
| contract | `buf lint`, `buf breaking` vs main, generated code up to date |
| eval | offline eval vs `evals/gates.offline.json`; report uploaded as artifact |
| image | multi-stage build, runs as non-root (uid 10001) |

## Branches

`sprint1/Ai/<type>/<feature-name>`, one feature per branch. `<type>` is one of
`feat`, `test`, `fix`, `chore`, `docs`, `refactor`.
