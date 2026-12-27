# `apps/` & `perf/` Audit Report (2026-12-27)

## Scope & Verification

- **Repository:** `SmartFinance` (`main` @ `3151080`)
- **Targets:** `apps/mobile`, `apps/admin_web`, and `perf/`
- **Toolkit note:** The overnight `sleepytoken` toolkit (`sf_audit`, 14/14 unit tests passing) targets Python/TS/JS/Go/Rust and therefore did not index Dart/Flutter sources under `apps/`. All findings below were verified directly against the live `SmartFinance` tree.

---

## 1. Verified `perf/` Findings & Applied Fixes

| ID | Severity | Location | Finding | Status |
|---|---|---|---|---|
| `PERF-H1` | **P0** | `perf/env/compose.perf.yaml` | `core-api.build.dockerfile` pointed to non-existent `deploy/docker/core-api.Dockerfile` (actual file is `deploy/docker/core.Dockerfile`). | **Fixed** |
| `PERF-H2` | **P0** | `perf/report/build.py` | `load_metrics()` / `build_comparison_markdown()` only handled flat numeric dicts and produced empty tables on real k6 `--summary-export` JSON (`metrics.<name>.values.<stat>`). Also treated Python `bool` as numeric and silently fell back to hardcoded metrics on misspelled `.json` file paths. | **Fixed** |
| `PERF-H3` | **P1** | `perf/k6/scenarios/sync_load.js` | `buildBatch()` omitted `__VU` (causing all VUs to collide on identical transaction UUIDs every iteration) and used 32-bit JS bitwise `& 0xffffffffffff` (truncating the 48-bit mask). | **Fixed** |
| `PERF-H4` | **P1** | `perf/tests/test_perf_scripts.py` | `perf/` had zero automated tests for report generation, deterministic seeding, and harness hygiene. | **Added** (6 unit tests) |
| `PERF-H5` | **P2** | `docs/performance/report.md` | Contains machine-specific `file:///home/antigravity/...` absolute links instead of repo-relative Markdown links. | Documented |

---

## 2. Verified `apps/` Coverage & Performance Audit (Dart/Flutter)

### Coverage Inventory (Static Import/Reference Scan)

| App | Non-Generated `lib/*.dart` | `test/*_test.dart` | Unreferenced `lib` Files |
|---|---:|---:|---:|
| `apps/mobile` | 182 | 97 | 55 |
| `apps/admin_web` | 7 | 4 | 0 |

### Highest-Priority Untested `apps/mobile` Modules

| Priority | File | LOC | Notes |
|---|---|---:|---|
| **P0** | `apps/mobile/lib/data/local/repositories/crypto_sync.dart` | 147 | Wallet/price refresh loop with stale-marking and partial failure handling; no direct unit tests. |
| **P0** | `apps/mobile/lib/data/local/repositories/crypto_repository.dart` | 128 | Local crypto portfolio persistence (`watchPortfolio`, `replaceAssets`); no direct unit tests. |
| **P1** | `apps/mobile/lib/ingestion/native_capture.dart` | 135 | Native SMS/notification capture bridge; no direct unit tests. |
| **P1** | `apps/mobile/lib/features/privacy/privacy_shredding_page.dart` | 398 | Largest untested UI screen (privacy/shredding workflow). |
| **P2** | `apps/mobile/lib/features/ledger/presentation/trash_page.dart` | 319 | Soft-delete/trash recovery screen; no direct widget test. |

### Low-Hanging Performance Observations in `apps/mobile`

1. **`apps/mobile/lib/core/sync/sync_engine.dart:54`** — `RegExp(r'^[0-9]{1,19}$')` is constructed on every pull-page iteration inside `while (true)`; hoist to a `static final RegExp`.
2. **`apps/mobile/lib/data/local/repositories/crypto_sync.dart:97-138`** — `_refresh()` queries `cryptoAssets` and calls `repository.replaceAssets()` per wallet inside a `for` loop without wrapping the 20-wallet batch in a single Drift transaction (N+1 SQLite round-trips).
3. **`apps/mobile/lib/data/local/repositories/review_repository.dart:122-149`** — Bulk review resolution updates each transaction sequentially inside a transaction loop (`await repository.update(...)` per row) rather than a single batched `UPDATE ... WHERE id IN (...)`.

> **Environment note:** Local Flutter SDK cache file `/home/emmwhy/flutter/bin/cache/engine.stamp` is owned by another user, causing `flutter`/`dart` CLI commands to prompt interactively on cache refresh. Dart source changes were therefore intentionally deferred to a follow-up PR where `make mobile-test` and `make mobile-lint` can run cleanly.
