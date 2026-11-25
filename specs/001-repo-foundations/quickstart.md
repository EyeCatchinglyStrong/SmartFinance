# Quickstart & Validation: Repo Foundations (001)

Runs the checks that prove spec 001 works. Contracts: [contracts/README.md](contracts/README.md). Data shapes: [data-model.md](data-model.md).

## Prerequisites

- Tools at the versions in `.tool-versions` (Go, Python 3.12, uv, Flutter stable, buf, golangci-lint, Java 17+). `mise install` or `asdf install` sets them up.
- Docker (only for `make test-integration` and a local Postgres).
- Android emulator, API 26+.

## 1. Setup and full verify (US1, SC-001, SC-002, SC-003)

```bash
make setup      # fails fast naming any missing/old tool
make verify     # format-check, lint, check-generated, test across all parts
make help       # lists every target
```

Expected: every step exits 0. `make verify` finishes in under 10 minutes.

Negative check: temporarily rename `buf` on PATH and run `make setup`. It should fail with `need buf >= <version>`.

## 2. Backend endpoint shape (US2, SC-004, SC-006)

```bash
docker run --rm -d --name sf-pg -e POSTGRES_PASSWORD=dev -p 5432:5432 postgres:16
psql postgres://postgres:dev@localhost:5432/postgres -f scripts/db/bootstrap.sql
export CORE_MIGRATE_DATABASE_URL='postgres://sf_core:dev@localhost:5432/postgres?sslmode=disable'
export CORE_DATABASE_URL='postgres://sf_core_app:dev@localhost:5432/postgres?sslmode=disable'
make migrate-up && make run-core-api
```

```bash
curl -s localhost:8080/healthz                       # {"status":"alive"}
curl -s localhost:8080/readyz                        # 200, database ok, ai degraded (AI not running)
curl -s -X POST localhost:8080/v1/_examples/money:allocate \
  -H 'Content-Type: application/json' \
  -d '{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1,1]}'
# parts: 334, 333, 333 (sum 1000)
curl -s -X POST localhost:8080/v1/_examples/money:allocate -H 'Content-Type: application/json' -d '{"total":{"amount_minor":"10.5","currency":"IRR"},"ratios":[]}'
# 422 problem+json, Persian title, invalid_params for total.amount_minor and ratios
curl -s -H 'Accept-Language: en' -X POST localhost:8080/v1/_examples/money:allocate -H 'Content-Type: application/json' -d '{}'
# 422 in English
curl -s localhost:8080/nope                          # 404 problem+json, request_id present
docker stop sf-pg; curl -s -o /dev/null -w '%{http_code}\n' localhost:8080/readyz   # 503
```

Open `http://localhost:8080/docs`: Swagger UI renders `openapi.yaml`. Restart with `APP_ENV=production`, and both `/docs` and `/v1/_examples/...` return 404.

## 3. Money and architecture guards (US3, SC-005, SC-008)

```bash
make core-test            # includes kernel/money property tests and archtest
make core-coverage        # kernel/money ≥ 95%
```

The archtest suite includes seeded bad fixtures (`tests/archtest/testdata/`): a domain package importing gin, a usecase importing gorm, and an entity with `Amount float64`. Each must be reported by name.

## 4. Mobile shell (US4, SC-007)

```bash
make mobile-test          # theme tokens, money formatter vectors, vault state machine, no-AI-URL test
make run-mobile           # emulator in airplane mode
```

Expected: the placeholder route renders RTL in IBM Plex Sans Arabic. `integration_test/vault_smoke_test.dart` writes then reads a row, and opening the file without the key fails. `scripts/check-design-tokens.sh` reports 0 violations.

## 5. Contracts (US5)

```bash
make generate && make check-generated   # no diff on a second run
cd proto && buf lint && buf breaking --against '../.git#branch=main,subdir=proto'
```

Negative check: delete field `message` from `PingResponse` and run `buf breaking`. It must fail naming the field. Revert the change.

## 6. AI service (US6)

```bash
make ai-lint ai-test
make run-ai &
make core-ping-ai         # core's generated client calls DiagnosticsService/Ping with X-Request-Id: demo-req-0001
```

Expected: the response echoes the message, and `observed_request_id` = `demo-req-0001`. AI logs are JSON containing `request_id":"demo-req-0001`.

## 7. Traceability and redaction (US7)

```bash
curl -s -D- -o /dev/null localhost:8080/healthz | grep -i x-request-id     # generated
curl -s -D- -o /dev/null -H 'X-Request-Id: bad id!' localhost:8080/healthz # replaced
make core-test-redaction ai-test-redaction                                  # shared vectors pass in both
```

With `SENTRY_DSN` unset, startup logs `error tracking disabled` and the services run normally.
