# Test strategy

How SmartFinance is tested, how to run each level, and which paths are left uncovered on purpose.
Spec reference: 001 SC-008 and SC-009 (rubric #9, #52).

Status column: **on main** means the command works today. **planned** means the level is
specified but the code or Make target does not exist yet; the command shown is the intended one
and may change when the target lands (001 T017, 001 `contracts/README.md` §1).

## Test levels

| Level | Service | What it checks | Command | Status |
|---|---|---|---|---|
| Unit | `services/core` | Pure logic in kernel, domain, use cases, infrastructure | `make core-test` (runs `go test -race ./...`) | on main |
| Property | `services/core` | Invariants over generated inputs, mainly `Money` (uses `pgregory.net/rapid`) | `make core-test` (same run) | on main |
| Architecture | `services/core` | Layer imports and the float ban (INV-7), via `tests/archtest` | `make core-test` (same run) | on main |
| Integration | `services/core` | Real PostgreSQL: migrations, constraints, schema isolation, readiness | `make core-test-integration` | on main |
| Coverage gate | `services/core` | Statement coverage floors (below) | `make core-coverage` | on main |
| Contract | `services/core` | Sealed REST and gRPC contracts, for example no user identifiers in AI protos | `cd services/core && go test ./tests/contract/...` | planned (001 T054) |
| Unit and property | `services/ai` | Python logic, with `hypothesis` for parsers and scrubbers | `make ai-test` | planned |
| Widget | `apps/mobile` | Flutter widgets and view models | `make mobile-test` | planned |
| Emulator integration | `apps/mobile` | End-to-end flows on an Android emulator (`integration_test`) | `make mobile-integration` | planned |

All levels together will run as `make test` and `make test-integration`, with `make verify` as the
pre-PR gate. Those aggregate targets do not exist yet. Until they do, run the per-service targets above.

Integration tests carry the `integration` build tag and skip themselves when no database URL is set
(`CORE_DATABASE_URL`, and `CORE_MIGRATE_DATABASE_URL` for migrations). The migration round-trip test
also skips when `pg_dump` is not on `PATH`.

## Coverage floors (SC-008)

Enforced by `services/core/scripts/coverage-gate.sh`; the build fails below any floor.

| Scope | Minimum statement coverage |
|---|---|
| `internal/kernel/money` | 95% |
| `internal/kernel`, `internal/domain`, `internal/usecase` | 80% |
| All of `services/core` | 75% |

The gate writes `services/core/coverage.html`. CI uploads it as a build artifact.

## Test data rules

- **Synthetic data only.** No real SMS bodies, card numbers, IBANs, person names or balances in
  tests, fixtures, prompts or commits (INV-1, INV-2; `CLAUDE.md` hard stop 4).
- Fixtures may copy the **layout** of real messages (wording, line breaks, separators, digit style)
  but every value in them is made up.
- **Money is `int64` Rials plus an ISO 4217 code.** Tests use integers too; no `float` in test
  code (INV-7).
- Vectors that more than one language must agree on live in the shared `testdata/` directory at the
  repo root as JSON, so Go, Python and Dart tests read the same cases. Today that is
  `money-format-vectors.json`, `crypto-address-vectors.json` and `crypto-valuation-expected.json`.
  Add a vector file there instead of copying cases between languages.

## Intentionally uncovered

- `cmd/` entry points, generated code (`gen/`) and `wire_gen.go` are excluded from the coverage
  profile. They hold wiring only; the behaviour behind them is tested through the packages they call.
- Integration tests are not part of the coverage numbers. They run without the race detector or
  coverage profile in `make core-test-integration`.
- Tests that need an external service (real crypto price providers, real banks) are not run in CI.
  Providers are replaced by fakes, such as `internal/infrastructure/crypto/fake.go`.
- Anything in the planned rows above has no coverage until its level lands.

## Where tests run

Pull requests run the `backend` job in `.github/workflows/ci.yml` when backend, contract or CI
files change. It runs format check (report only), lint, unit tests, the coverage gate and integration
tests. Integration tests are report-only for now, so a failure there shows as a red step and an
annotation without failing the job.
