# Sprint 3–5 Task Estimates (features 012–021, unassigned)

> **Superseded 2026-12-15.** Assignments here are replaced by [`sprint-plan-2026-12-16.md`](sprint-plan-2026-12-16.md). Kept for history.

Estimates for the 219 tasks generated on 2026-11-15 for the remaining scope (`specs/012`–`specs/021`). Full list: [`next-tasks.csv`](next-tasks.csv). Owners: `owner` holds applied assignments (Mohammad Yavari's 103, also set on GitHub and Jira); `proposed_owner` holds everyone's proposed owner, not applied until they agree. See [`sprint3-5-assignments.md`](sprint3-5-assignments.md). Method and hour scale are the same as Sprint 1 ([`sprint1-task-distribution.md`](sprint1-task-distribution.md) §7), so numbers are comparable.

## 1. Method

1. Each task gets a size from its text: **S** (merge, record, small doc), **M** (tests only or small implementation), **L** (tests + implementation), **design** (per mockup, scaled by how many mockups the task creates), **data** (fixtures/vectors). A `+` marks integration-heavy work (emulators, E2E, golden tests, gRPC, RabbitMQ/outbox, LLM, CI, Helm/k3s, migrations, Flutter Web), where agents need more human help.
2. Hours per task, careful / trust: S 0.3 / 0.1 · M 0.9 / 0.4 · M+ 1.3 / 0.7 · L 1.8 / 0.8 · L+ 2.5 / 1.3 · design 0.6 / 0.1 per mockup · data 1.5 / 0.8. These are the Sprint 1 values after its calibration against Mohammad Yavari's real throughput.
3. Ranges are −20 % / +25 %. Re-estimate once Sprint 1's real numbers for other people come in; only one person has finished a full Sprint 1 load so far, so the calibration rests on one data point.
4. Not included: design **approval** time (human), waiting on the team's VPS/domain (019), and code review by others.

## 2. Totals by feature

| Feature | Sprint | Tasks | front | back | ai | devops | design | Careful (h) | Trust (h) |
|---|:-:|--:|--:|--:|--:|--:|--:|--:|--:|
| [012-budgets-recurring](../../specs/012-budgets-recurring/tasks.md) — Budgets, Threshold Alerts & Recurring Payments | 3 | 18 | 17 | 0 | 0 | 0 | 1 | 23–36 | 10–16 |
| [013-shared-spaces](../../specs/013-shared-spaces/tasks.md) — Shared Spaces & Bill Splitting | 4 | 28 | 8 | 16 | 0 | 2 | 2 | 37–58 | 17–27 |
| [014-analytics-export](../../specs/014-analytics-export/tasks.md) — Analytics, Reports & Data Export | 3 | 14 | 12 | 0 | 0 | 1 | 1 | 19–30 | 9–14 |
| [015-settings-security](../../specs/015-settings-security/tasks.md) — Settings & Security | 3 | 11 | 10 | 0 | 0 | 0 | 1 | 14–22 | 6.1–9.5 |
| [016-cloud-sync](../../specs/016-cloud-sync/tasks.md) — Opt-In Encrypted Cloud Sync & Restore | 4 | 28 | 9 | 16 | 0 | 2 | 1 | 38–59 | 18–28 |
| [017-privacy-shredding](../../specs/017-privacy-shredding/tasks.md) — Privacy Audit, Transparency & Crypto-Shredding | 3 | 22 | 10 | 8 | 1 | 2 | 1 | 28–44 | 13–21 |
| [018-admin-portal](../../specs/018-admin-portal/tasks.md) — Web Admin Portal, Template Studio & Quality Dashboard | 4 | 37 | 9 | 18 | 6 | 3 | 1 | 52–81 | 25–39 |
| [019-cloud-infra-deploy](../../specs/019-cloud-infra-deploy/tasks.md) — Cloud Infrastructure, Deployment & Observability | 5 | 26 | 1 | 1 | 0 | 24 | 0 | 29–45 | 15–23 |
| [020-performance-hardening](../../specs/020-performance-hardening/tasks.md) — Performance Baseline, Load Testing, Optimization & NFRs | 5 | 22 | 0 | 15 | 2 | 5 | 0 | 22–34 | 10–16 |
| [021-rubric-closeout](../../specs/021-rubric-closeout/tasks.md) — Rubric Close-Out (Cross-Cutting Evidence) | 3 | 13 | 0 | 7 | 0 | 3 | 3 | 20–32 | 9–14 |
| **Total** | | **219** | 76 | 81 | 9 | 42 | 11 | **282–441** | **134–209** |

## 3. Totals by sprint and domain (careful h / trust h, midpoint)

| Sprint | front | back | ai | devops | design | Total |
|:-:|--:|--:|--:|--:|--:|--:|
| 3 | 83 / 40 | 20 / 10 | 1 / 1 | 6 / 3 | 22 / 7 | **132 / 60** |
| 4 | 51 / 25 | 82 / 40 | 11 / 6 | 7 / 4 | 7 / 1 | **158 / 75** |
| 5 | 1 / 0 | 20 / 9 | 2 / 1 | 40 / 21 | 0 / 0 | **63 / 32** |

At 4.5 focused hours a day (Sprint 1 assumption), the whole set is about 78 person-days careful or 37 person-days trust, spread across eight people and three sprints.

## 4. Blocked tasks

- **25 tasks wait for a design approval** (marked `design_gate=yes`). Their mockups are the `[design]` tasks at the top of each feature; approval is the human designer's call (Constitution Art. VII).
- **2 task(s) wait for team inputs** (`needs_human=yes`): 019 needs the VPS, domain DNS, ACME email, SSH keys, and alert webhook.
- Cross-feature prerequisites (Sprint 1 work that must land first) are listed in each `tasks.md` header; the biggest is 005's auth backend (DEK provider, JWT, rate limiter, Idempotency), which 013, 016, 017, and 018 all build on.

## 5. Per-feature task lists

<details><summary>012-budgets-recurring — 18 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 1.8 | 0.3 |  | Create `docs/design-system/screens/c09_budget_editor.{html,png}` (sheet: category rows with `Am … |
| T002 | front |  | L+ | 2.5 | 1.3 |  | Write the drift migration test, then add tables `budgets`, `budget_alert_log`, `recurring_serie … |
| T003 | front |  | L | 1.8 | 0.8 |  | Write tests (Farvardin 31-day, Mehr 30-day, Esfand leap/non-leap, 00:10 Tehran on the 1st, days … |
| T004 | front |  | L | 1.8 | 0.8 |  | Write a 20-case fixture matrix (splits across two budgets, child category, transfer, soft-delet … |
| T005 | front |  | L | 1.8 | 0.8 |  | Write tests, then implement basis-point percent, status mapping (stable/warning/over), remainin … |
| T006 | front | US1 | L | 1.8 | 0.8 |  | Write tests for `budget_controller.dart` (`budgetMonthProvider(periodYm)`: totals over budgeted … |
| T007 | front | US1 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `s10_budget_limits.png` (populated, over-budget banner, war … |
| T008 | front | US1 | M | 0.9 | 0.4 |  | Performance test: 2,000 synthetic transactions in the month → S10 first frame < 300 ms on the r … |
| T009 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by c09 approval) Write tests (effective-from row on change, history preserved, subtree … |
| T010 | front | US3 | L | 1.8 | 0.8 |  | Write a property test (200 randomized ingest/edit/re-classify/restart events → each (budget, pe … |
| T011 | front | US3 | M+ | 1.3 | 0.7 |  | Wire `BudgetAlertEvaluator.onLedgerWrite` into the 006 ingestion batch, 008 manual entry/edit/d … |
| T012 | front | US3 | L | 1.8 | 0.8 |  | Write tests with a fake plugin, then implement `core/notifications/local_notifier.dart` (`budge … |
| T013 | front | US3 | S | 0.3 | 0.1 |  | Add ARB keys and the M05 renderer case for `budget_threshold` (80% and 100% copy per the approv … |
| T014 | front | US4 | L | 1.8 | 0.8 |  | Write tests (weekly/monthly/yearly seeds, jitter within tolerance, amount outliers, < 3 occurre … |
| T015 | front | US4 | L+ | 2.5 | 1.3 | design | (Blocked by c10 approval) Write widget + golden tests, then implement `recurring_slip.dart` on … |
| T016 | front |  | M+ | 1.3 | 0.7 |  | Patrol E2E `integration_test/budget_test.dart`: create 3 budgets → ingest synthetic SMS crossin … |
| T017 | front |  | M | 0.9 | 0.4 |  | Network guard test: run the budget suite with a fake HTTP client that fails on any call; 0 requ … |
| T018 | front |  | S | 0.3 | 0.1 |  | Update `docs/design-system/SCREEN_CATALOG.md` usage notes and `specs/RUBRIC-COVERAGE.md` (#11 E … |

</details>

<details><summary>013-shared-spaces — 28 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 2.4 | 0.4 |  | Create mockups `c12_space_create_join`, `c13_space_add_expense` (payer picker, `AmountField`, d … |
| T002 | design |  | design | 0.6 | 0.1 |  | Create `c15_app_menu.{html,png}`: sheet from the S02 top bar listing «فضاهای اشتراکی», «گزارش‌ه … |
| T003 | back |  | data | 1.5 | 0.8 |  | Write `testdata/split-allocation-vectors.json` (≥ 60 cases: equal/percent/exact, 1 Rial over 3, … |
| T004 | back |  | S | 0.3 | 0.1 |  | Merge `contracts/openapi-spaces.yaml` into `services/core/api/openapi.yaml` (if not already mer … |
| T005 | devops |  | S | 0.3 | 0.1 |  | Regenerate the Dart client (`apps/mobile/packages/smartfinance_api`) for the `spaces` tag via ` … |
| T006 | back |  | L+ | 2.5 | 1.3 |  | Write migration test, then add `services/core/migrations/0000NN_core_spaces.{up,down}.sql` per … |
| T007 | back |  | L | 1.8 | 0.8 |  | Write tests from the shared vectors, then confirm/extend `kernel/money.Allocate` for weights an … |
| T008 | back |  | L | 1.8 | 0.8 |  | Write tests (round-trip, AAD mismatch fails, DEK destroy makes ciphertext unreadable), then imp … |
| T009 | back |  | L+ | 2.5 | 1.3 |  | Write tests, then implement domain entities (`Space`, `SpaceMember`, `SpaceExpense`, `Share`, ` … |
| T010 | back |  | L | 1.8 | 0.8 |  | Write tests (balances sum to 0, greedy ≤ n−1 transfers and zeroes all balances over 1,000 rando … |
| T011 | back |  | L | 1.8 | 0.8 |  | Write tests, then implement `SpaceMembershipMiddleware` (non-member → 404) and `RequireSpaceRol … |
| T012 | back | US1 | L+ | 2.5 | 1.3 |  | Write integration tests (create → owner + code; join valid/expired/rotated/wrong; claim placeho … |
| T013 | back | US2 | L+ | 2.5 | 1.3 |  | Write integration tests (equal/exact/percent, exact mismatch → 422 with `invalid_params`, retry … |
| T014 | back | US3 | L+ | 2.5 | 1.3 |  | Write integration tests (pending → confirmed by receiver only, double confirm idempotent, sende … |
| T015 | back | US3 | M | 0.9 | 0.4 |  | Audit entries for every FR-050 action (IDs only) and an encryption-leak scan test: after the su … |
| T016 | front | US1 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `s11_shared_spaces.png` (populated, guest/empty after c16 a … |
| T017 | front | US1 | L | 1.8 | 0.8 | design | (Blocked by c12 approval) Write tests, then implement `create_join_sheet.dart` (create, join by … |
| T018 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by c13 approval) Write tests using the shared vectors for `split_allocator.dart` (Dart … |
| T019 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by c13 approval) Write tests, then implement `share_to_space_action.dart` on S05: desc … |
| T020 | front | US4 | L | 1.8 | 0.8 | design | (Blocked by c14 approval) Write tests, then implement `space_settings_sheet.dart` (owner vs mem … |
| T021 | front | US3 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `s12_space_detail_splitter.png`, then implement `space_deta … |
| T022 | front | US3 | L | 1.8 | 0.8 |  | Write tests, then implement `share_summary.dart` (ARB text + PNG from `RepaintBoundary`, `share … |
| T023 | back | US4 | L+ | 2.5 | 1.3 |  | Write integration tests, then implement `members.go` and routes `PATCH/DELETE /v1/spaces/{id}`, … |
| T024 | back | US4 | S | 0.3 | 0.1 |  | Register a `UserDeletionHandler` with the 017 registry: tombstone memberships (`kind = deleted` … |
| T025 | back |  | M | 0.9 | 0.4 |  | API test matrix for every `spaces` operation covering 200/201/204, 400/422, 401, 403, 404, 409, … |
| T026 | front |  | M+ | 1.3 | 0.7 |  | Two-device Patrol E2E `integration_test/spaces_test.dart` against `make dev-up`: create → join … |
| T027 | devops |  | M+ | 1.3 | 0.7 |  | Add the spaces scenario (`GET /v1/spaces/{id}` with 2,000 expenses) to the 020 k6 suite seed sc … |
| T028 | back |  | S | 0.3 | 0.1 |  | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC adds space roles, #11 E2E, #17 atomic expense write) … |

</details>

<details><summary>014-analytics-export — 14 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 1.2 | 0.2 |  | Create `c17_export_states.{html,png}` (generating slip with progress, done slip with «ذخیره در … |
| T002 | front |  | L+ | 2.5 | 1.3 |  | Write tests, then extract 011's spend predicate into a shared drift fragment `spendWhere()` and … |
| T003 | front |  | L | 1.8 | 0.8 |  | Write tests (Saturday-start week, season boundaries, year, week crossing Jalali year end, futur … |
| T004 | front |  | L | 1.8 | 0.8 |  | Write tests, then implement `export/cell_escape.dart` (`=`, `+`, `-`, `@`, tab, CR prefixed wit … |
| T005 | front | US1 | L | 1.8 | 0.8 |  | Write a 16-case matrix (4 periods × 4 fixtures incl. splits, transfers, deletes, zero income), … |
| T006 | front | US1 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `s13_analytics_reports.png` (month populated, week, season, … |
| T007 | front | US2 | L | 1.8 | 0.8 |  | Write content tests (sheet names, RTL flag, column order, int cells, ≥ 2^53 → text, Toman displ … |
| T008 | front | US2 | L+ | 2.5 | 1.3 | design | (Blocked by c18 approval) Write tests (page-1 raster golden, Vazirmatn embedded, no network), t … |
| T009 | devops | US2 | M+ | 1.3 | 0.7 |  | Add a CI step to the mobile job: run the exporter test that writes sample XLSX/CSV into `build/ … |
| T010 | front | US3 | L | 1.8 | 0.8 |  | Write tests (allow-list only, `raw_messages` never present, schema_version, integer strings, UT … |
| T011 | front |  | L | 1.8 | 0.8 | design | (Blocked by c17 approval) Write tests, then implement `export_runner.dart` (isolate, temp dir, … |
| T012 | front |  | M+ | 1.3 | 0.7 | design | (Blocked by c15 approval) Implement the c15 app menu sheet on the S02 top bar with route `/repo … |
| T013 | front |  | M+ | 1.3 | 0.7 |  | Patrol E2E `integration_test/reports_test.dart`: open S13 via c15 → switch periods → export XLS … |
| T014 | front |  | M | 0.9 | 0.4 |  | Network guard test: whole feature suite with a failing HTTP client → 0 calls (FR-030) |

</details>

<details><summary>015-settings-security — 11 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 1.8 | 0.3 |  | Replace «رمزگذاری سرتاسری» on S14 and the M05 backup card with copy accurate under ADR-0008 (re … |
| T002 | front |  | L | 1.8 | 0.8 |  | Write tests (FakeClock: each timeout 0/30/60/300 s; change PIN with wrong current PIN counts to … |
| T003 | front |  | L | 1.8 | 0.8 |  | Write tests, then add `core/sync/sync_status_provider.dart` (interface + `unavailable` stub) an … |
| T004 | front | US1 | L+ | 2.5 | 1.3 | design | (Blocked by S14 re-approval) Write widget + golden tests against the re-approved `s14_settings_ … |
| T005 | front | US1 | L | 1.8 | 0.8 | design | (Blocked by c19 approval) Write tests, then implement `timeout_sheet.dart` (FR-003) |
| T006 | front | US1 | L | 1.8 | 0.8 |  | Write tests, then implement `change_pin_flow.dart` (current PIN or strong biometric → c06 set/c … |
| T007 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by S14 re-approval) Write tests (immediate currency switch on S02/S07/S10/S13; auto-hi … |
| T008 | front | US3 | L | 1.8 | 0.8 |  | Write tests, then implement `account_block.dart` (guest → S16; signed-in masked phone; sync row … |
| T009 | front | US3 | S | 0.3 | 0.1 |  | Implement the S15 link row (`/privacy`, 017) and version footer via `package_info_plus` with a … |
| T010 | front |  | M+ | 1.3 | 0.7 |  | Patrol E2E `integration_test/settings_test.dart`: c15 → S14 → timeout 30 s → background → locke … |
| T011 | front |  | M | 0.9 | 0.4 |  | Persistence round-trip test for every S14 control across a simulated restart (SC-002) |

</details>

<details><summary>016-cloud-sync — 28 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 1.8 | 0.3 |  | Create `c20_sync_consent`, `c21_sync_restore`, `c22_sync_turn_off` (HTML+PNG) in `docs/design-s … |
| T002 | back |  | S | 0.3 | 0.1 |  | Merge `contracts/openapi-sync.yaml` into `services/core/api/openapi.yaml` if not merged by the … |
| T003 | back |  | data | 1.5 | 0.8 |  | Write `testdata/sync-lww-vectors.json` (≥ 40 cases: newer/older timestamp, same timestamp highe … |
| T004 | devops |  | S | 0.3 | 0.1 |  | Regenerate the Dart client for tag `sync`; extend `check-generated` |
| T005 | back |  | L+ | 2.5 | 1.3 |  | Write migration test, then add `0000NN_core_replica.{up,down}.sql` (six replica tables, `sync_d … |
| T006 | back |  | L | 1.8 | 0.8 |  | Write tests (each table: allowed fields accepted, unknown → `invalid_fields`, MinorUnits parsin … |
| T007 | back |  | L | 1.8 | 0.8 |  | Write tests (round-trip, AAD binding to table/id/field, wrong user DEK fails), then implement ` … |
| T008 | back |  | L+ | 2.5 | 1.3 |  | Write integration tests from the LWW vectors, then implement `replica_repository.go` single-sta … |
| T009 | back |  | L+ | 2.5 | 1.3 |  | Write integration tests (insert, update changing category/amount/month, tombstone, split replac … |
| T010 | back | US1 | L+ | 2.5 | 1.3 |  | Write integration tests (500-record batch in one transaction; failure on record 400 rolls back … |
| T011 | back | US2 | L+ | 2.5 | 1.3 |  | Write integration tests (cursor paging across tables, `has_more`, decrypted fields, other user' … |
| T012 | back | US3 | L | 1.8 | 0.8 |  | Write tests, then implement `status.go` and `GET /v1/sync/status` (record count, last push, dev … |
| T013 | back |  | M | 0.9 | 0.4 |  | Encryption scan test: after the suite, dump replica tables and captured logs, grep for syntheti … |
| T014 | front |  | L+ | 2.5 | 1.3 |  | Write migration + trigger tests (insert/update on six tables → `sync_changes`; no entry while ` … |
| T015 | front |  | L | 1.8 | 0.8 |  | Write tests (each table fixture → exact field list; raw SMS / crypto address / token markers ab … |
| T016 | front |  | L | 1.8 | 0.8 |  | Write tests with a fake API (push batches of 500, resume after failure at batch 7, stale → pull … |
| T017 | front |  | L+ | 2.5 | 1.3 |  | Write tests, then implement `sync_scheduler.dart` (foreground 30 s debounce, WorkManager 6 h un … |
| T018 | front | US1 | L+ | 2.5 | 1.3 | design | (Blocked by c20 approval) Write widget + golden tests, then implement `consent_sheet.dart` and … |
| T019 | front | US3 | L | 1.8 | 0.8 | design | (Blocked by c21 approval) Write tests, then implement `restore_sheet.dart` after sign-in when ` … |
| T020 | front | US1 | M+ | 1.3 | 0.7 | design | (Blocked by M05 re-approval) Produce the `backup_completed` M05 notification on first success a … |
| T021 | front | US4 | L | 1.8 | 0.8 | design | (Blocked by c22 approval) Write tests, then implement `turn_off_sheet.dart` (stop only / stop + … |
| T022 | back | US4 | L+ | 2.5 | 1.3 |  | Write integration tests, then implement `delete_replica.go` + `DELETE /v1/sync/replica` (one tr … |
| T023 | back |  | S | 0.3 | 0.1 |  | Register a `UserDeletionHandler` with 017's registry deleting replica rows, rollups, and `sync_ … |
| T024 | back |  | L | 1.8 | 0.8 |  | Write tests, then implement `summary.go` + `GET /v1/dashboard/summary` reading only `monthly_ro … |
| T025 | back |  | M | 0.9 | 0.4 |  | API test matrix for every `sync` operation (200/204, 400, 401, 403, 404, 409, 413, 422, 429) an … |
| T026 | front |  | M+ | 1.3 | 0.7 |  | Two-emulator Patrol E2E `integration_test/sync_test.dart`: enable on A → restore on B → edit on … |
| T027 | devops |  | M+ | 1.3 | 0.7 |  | Add push (500 records) and summary scenarios + seed script `scripts/perf/seed_replica.sql` to t … |
| T028 | back |  | S | 0.3 | 0.1 |  | Update `specs/RUBRIC-COVERAGE.md` (#17 push transaction, #44 rollups) and architecture §7.6 wit … |

</details>

<details><summary>017-privacy-shredding — 22 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 2.4 | 0.4 |  | Fix S15 and M02 copy to match architecture §7.7 (server rows deleted and encrypted fields unrea … |
| T002 | back |  | M | 0.9 | 0.4 |  | Amend ADR-0008 "Consequences" with the key-outside-backup rule (research R2) and write `docs/se … |
| T003 | back |  | S | 0.3 | 0.1 |  | Merge `contracts/openapi-account.yaml` into `openapi.yaml` (add 200/4xx examples), `oasdiff bre … |
| T004 | devops |  | S | 0.3 | 0.1 |  | Regenerate the Dart client for the new operations |
| T005 | back |  | L+ | 2.5 | 1.3 |  | Write migration test, then add migration `0000NN_core_user_keys` (create `core.user_keys`, copy … |
| T006 | back |  | L | 1.8 | 0.8 |  | Write tests, then implement `usecase/account/registry.go` (`UserDeletionHandler`, ordered regis … |
| T007 | back | US4 | L+ | 2.5 | 1.3 |  | Write integration tests (all handlers run; handler failure rolls back incl. key deletion; secon … |
| T008 | back | US4 | L+ | 2.5 | 1.3 |  | Write integration tests, then implement `account_controller.go`: `DELETE /v1/me` and `DELETE /v … |
| T009 | back | US4 | S | 0.3 | 0.1 |  | Switch the admin CLI `api user delete --phone` to the same use case with an audit entry (FR-043 … |
| T010 | ai | US4 | M+ | 1.3 | 0.7 |  | Add an integration test in `services/ai` that a `user.deleted` message published by core's outb … |
| T011 | devops | US4 | M+ | 1.3 | 0.7 |  | Write `scripts/db/test_backup_shred.sh` and a CI job: seed a user with envelope fields → `pg_du … |
| T012 | front |  | L | 1.8 | 0.8 |  | Write tests (field-name extraction from nested JSON, path templating, no values stored, 500-row … |
| T013 | front | US1 | L+ | 2.5 | 1.3 | design | (Blocked by S15 re-approval) Write widget + golden tests against the re-approved `s15_privacy_a … |
| T014 | front | US1 | L | 1.8 | 0.8 | design | (Blocked by S15 re-approval) Write tests (latest raw message used; synthetic fallback labelled; … |
| T015 | front | US3 | L+ | 2.5 | 1.3 | design | (Blocked by S15 re-approval) Write tests, then implement `storage_facts.dart` (cipher version, … |
| T016 | front | US3 | M+ | 1.3 | 0.7 |  | Add `isInsideSecureHardware` and `deleteKey` methods to the existing Kotlin Keystore channel wi … |
| T017 | front | US2 | L+ | 2.5 | 1.3 | design | (Blocked by c23 approval) Write widget + golden tests, then implement `outbound_log_page.dart` … |
| T018 | front | US4 | L | 1.8 | 0.8 | design | (Blocked by M02 re-approval + c24 approval) Write tests (exact normalized phrase «حذف کامل» ena … |
| T019 | front | US4 | L | 1.8 | 0.8 |  | Write tests with fakes (signed-in: `DELETE /v1/me` then wipe; guest: `DELETE /v1/devices/me`; n … |
| T020 | front | US4 | M+ | 1.3 | 0.7 |  | Android instrumented test: after shred, DB file/WAL/SHM, Keystore alias, secure storage (except … |
| T021 | front |  | M+ | 1.3 | 0.7 |  | Patrol E2E `integration_test/privacy_test.dart`: S14 → S15 → scrubber → outbound log → M02 → S0 … |
| T022 | back |  | M | 0.9 | 0.4 |  | API test matrix (204, 401, 403, 429) and update `specs/RUBRIC-COVERAGE.md` (#30 data protection … |

</details>

<details><summary>018-admin-portal — 37 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 2.4 | 0.4 |  | Create `c25_template_editor`, `c26_publish_confirm`, `c28_admin_login_states` (desktop, Receipt … |
| T002 | back |  | S | 0.3 | 0.1 |  | Merge `contracts/openapi-admin.yaml` into `openapi.yaml`; `oasdiff breaking` = 0; add an `admin … |
| T003 | devops |  | M+ | 1.3 | 0.7 |  | Wire `make generate` for the admin Dart client and the new proto; extend `check-generated` |
| T004 | back |  | data | 1.5 | 0.8 |  | Write `testdata/skeleton-vectors.json` (≥ 80 cases: synthetic messages → expected skeleton or ` … |
| T005 | ai |  | M+ | 1.3 | 0.7 |  | Review and move `contracts/admin.proto.draft` to `proto/smartfinance/ai/v1/admin.proto` (AI own … |
| T006 | back |  | L+ | 2.5 | 1.3 |  | Write migration test, then add `0000NN_core_admin` (admin_credentials with role trigger, templa … |
| T007 | ai |  | M+ | 1.3 | 0.7 |  | Add AI migration for `template_skeletons`, `skeleton_clusters`, `template_proposals_ai` (owner … |
| T008 | back | US1 | L | 1.8 | 0.8 |  | Write tests (Argon2id params, TOTP ±1 step and replay rejection, breached-password list), then … |
| T009 | back | US1 | L+ | 2.5 | 1.3 |  | Write integration tests (login success → cookie + token; generic 401 on any wrong factor; 6th f … |
| T010 | back | US1 | M | 0.9 | 0.4 |  | Extend `api admin grant` with `--email` (one-time password + TOTP URI printed once, audited) an … |
| T011 | back | US1 | M | 0.9 | 0.4 |  | Generated route-table test: every `/admin/v1/*` route except login/refresh → 401 without token, … |
| T012 | back | US2 | L | 1.8 | 0.8 |  | Write tests, then implement `templates.go` + `GET /admin/v1/templates` (active bundle, fixture … |
| T013 | back | US2 | L+ | 2.5 | 1.3 |  | Write integration tests (create from template/proposal/empty; concurrent PUT → 409; delete), th … |
| T014 | back | US2 | L | 1.8 | 0.8 |  | Write tests (RE2-unsafe → error; 2 KB size limit; failing fixture diff; unknown taxonomy id; cl … |
| T015 | back | US2 | L+ | 2.5 | 1.3 |  | Write integration tests (needs `catalog_publisher`; stale TOTP or replay → 401; failing draft → … |
| T016 | back | US3 | L+ | 2.5 | 1.3 |  | Write integration tests (device token required; > 20 items → 422; 21st item/day/device → 429; c … |
| T017 | back | US3 | L | 1.8 | 0.8 |  | Write tests (day ≤ today, duplicate day per device → 409, counts only), then implement `catalog … |
| T018 | ai | US3 | L | 1.8 | 0.8 |  | Write tests (vectors + hypothesis red-team: only allowed placeholders, no digit runs, lexicon n … |
| T019 | ai | US3 | L | 1.8 | 0.8 |  | Write tests (dedupe by hash, shape key normalization, distinct-device count, muted clusters ign … |
| T020 | ai | US3 | L+ | 2.5 | 1.3 |  | Write tests with the deterministic fake LLM (valid YAML parsed; non-RE2 or failing proposals di … |
| T021 | back | US3 | L | 1.8 | 0.8 |  | Write tests (idempotent on redelivery via `processed_events`; malformed message → DLQ), then im … |
| T022 | back | US3 | M+ | 1.3 | 0.7 |  | Implement `proposals.go` + `GET /admin/v1/proposals`, `GET …/samples` (AI proxy), `POST …:rejec … |
| T023 | ai | US4 | L+ | 2.5 | 1.3 |  | Write tests over seeded prediction/feedback/LLM-call rows (level shares sum to 10000 bp, bucket … |
| T024 | back | US4 | L | 1.8 | 0.8 |  | Write tests (AI down → 503; INV-9 contract scan of every admin response for synthetic user mark … |
| T025 | front | US1 | L+ | 2.5 | 1.3 |  | Scaffold `apps/admin_web` (Flutter Web, RTL `fa`, bundled fonts, Receipt desktop theme from 004 … |
| T026 | front | US2 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `a02_parser_studio.png`, then implement the A02 template li … |
| T027 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by c25 approval) Write tests, then implement the draft editor (YAML editor with monosp … |
| T028 | front | US2 | L | 1.8 | 0.8 | design | (Blocked by c26 approval) Write tests, then implement publish confirmation with TOTP step-up an … |
| T029 | front | US4 | L+ | 2.5 | 1.3 |  | Write widget + golden tests against `a03_metrics_dashboard.png`, then implement A03 with window … |
| T030 | front |  | M+ | 1.3 | 0.7 |  | Playwright smoke `apps/admin_web/e2e/smoke.spec.ts` against the Compose stack: login (test TOTP … |
| T031 | front | US5 | L | 1.8 | 0.8 |  | Write tests from `testdata/skeleton-vectors.json`, then implement `skeleton_builder.dart` on th … |
| T032 | front | US5 | M+ | 1.3 | 0.7 | design | (Blocked by c27 approval) Implement the consent toggle (`skeleton_upload_consent`, default off) … |
| T033 | front | US5 | L+ | 2.5 | 1.3 |  | Write tests (no uploads without consent; ≤ 20/day; dedupe; parse stats only with c07 consent; o … |
| T034 | devops |  | M+ | 1.3 | 0.7 |  | Add `deploy/docker/admin-web.Dockerfile` (Flutter web build stage → files copied into the Nginx … |
| T035 | devops |  | M+ | 1.3 | 0.7 |  | CI: admin web job (analyze, test, build web), image publish tag aligned with release-please, an … |
| T036 | back |  | M | 0.9 | 0.4 |  | Add 200 + 4xx examples for every new operation and API tests for 200/400/401/403/404/409/422/42 … |
| T037 | back |  | S | 0.3 | 0.1 |  | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC admin portal, #19 frontend in Compose, #59/#61 AI in … |

</details>

<details><summary>019-cloud-infra-deploy — 26 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | devops |  | M+ | 1.3 | 0.7 | human | Add `deploy/inventory/production.env.example`, `.sops.yaml` (age recipients placeholders), git- … |
| T002 | devops |  | M+ | 1.3 | 0.7 |  | CI job `chart-ci.yml`: `shellcheck` + `bats` for `scripts/ops/`, `helm lint`, `helm unittest`, … |
| T003 | devops | US1 | L+ | 2.5 | 1.3 |  | Write `bats` tests (in an `ubuntu:24.04` container) for each guard, then implement `scripts/ops … |
| T004 | devops | US1 | M+ | 1.3 | 0.7 | design | (Blocked by human inputs) Run provisioning on the VPS; commit `ufw status verbose`, `nmap` outp … |
| T005 | devops | US1 | M+ | 1.3 | 0.7 |  | Implement `setup-edge-nginx.sh` + `deploy/edge-nginx/smartfinance.conf`: webroot ACME, certbot … |
| T006 | back | US1 | M+ | 1.3 | 0.7 |  | Write a test that cookies set by core-api (admin refresh, any future cookie) carry `Secure` whe … |
| T007 | devops | US2 | L+ | 2.5 | 1.3 |  | Write `helm unittest` cases (replica counts per env, probes on `/live` `/ready`, PDBs, resource … |
| T008 | devops | US2 | M+ | 1.3 | 0.7 |  | Add data-store templates: Postgres (pgvector) StatefulSet + PVC + bootstrap Job (002 `bootstrap … |
| T009 | devops | US2 | M+ | 1.3 | 0.7 |  | Add the pre-upgrade migrations Job (core `migrate` + AI runner, owner roles) and document the e … |
| T010 | devops | US2 | M+ | 1.3 | 0.7 |  | Add ingress-nginx (Helm, NodePort on localhost) and Ingress objects for `api.` and `admin.` (wi … |
| T011 | devops | US2 | M+ | 1.3 | 0.7 |  | SOPS/age secrets: `deploy/helm/secrets/{staging,production}.enc.yaml` with placeholders, helm-s … |
| T012 | devops | US2 | M+ | 1.3 | 0.7 |  | Write `deploy/README.md`: cluster bootstrap from zero, install order (ingress → observability → … |
| T013 | devops | US2 | M+ | 1.3 | 0.7 |  | Resilience check on staging: k6 20 VUs for 60 s while deleting one core-api pod → 0 failed requ … |
| T014 | devops | US3 | M+ | 1.3 | 0.7 |  | Implement `/usr/local/bin/sf-deploy` wrapper (installed by provisioning) and the forced-command … |
| T015 | devops | US3 | M+ | 1.3 | 0.7 |  | Write `.github/workflows/deploy.yml`: on `main` after `publish`, deploy staging via SSH with `- … |
| T016 | devops | US3 | M+ | 1.3 | 0.7 |  | Write `.github/workflows/rollback.yml` (`workflow_dispatch` env + revision → `sf-deploy rollbac … |
| T017 | front | US3 | M | 0.9 | 0.4 |  | Add mobile `staging`/`production` flavors with API base URLs (`flavors.dart`, Gradle product fl … |
| T018 | devops | US4 | M+ | 1.3 | 0.7 |  | Install kube-prometheus-stack (`deploy/observability/kube-prometheus-stack.values.yaml`: retent … |
| T019 | devops | US4 | M+ | 1.3 | 0.7 |  | Provision dashboards as JSON: «Node» (CPU, RAM, disk, network), «API» (RPS, p50/p95/p99, error … |
| T020 | devops | US4 | L+ | 2.5 | 1.3 |  | Write `promtool` rule tests, then add PrometheusRules (5xx > 2% 5 m, p95 > 500 ms 10 m, DLQ > 0 … |
| T021 | devops | US5 | M+ | 1.3 | 0.7 |  | Install Loki (single-binary, filesystem PVC, 14-day retention, compactor) and Grafana Alloy Dae … |
| T022 | devops | US6 | L+ | 2.5 | 1.3 |  | Write `bats` tests with a local Postgres container, then implement `backup-postgres.sh` (per-sc … |
| T023 | devops | US6 | M | 0.9 | 0.4 |  | Implement `restore-postgres.sh` (decrypt, `pg_restore --clean --if-exists`, confirmation prompt … |
| T024 | devops |  | M | 0.9 | 0.4 |  | Write `docs/ops/runbook.md` (deploy, rollback, restore, cert renewal failure, node loss with RT … |
| T025 | devops |  | S | 0.3 | 0.1 |  | Update `specs/RUBRIC-COVERAGE.md` rows #5, #6, #23, #33, #34, #36, #37, #38, #40, #51 from Defe … |
| T026 | devops |  | M | 0.9 | 0.4 |  | Run the OWASP ZAP baseline (002) against `https://api.${DOMAIN}` on staging and commit the repo … |

</details>

<details><summary>020-performance-hardening — 22 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | back |  | M | 0.9 | 0.4 |  | Write `docs/architecture/nfr.md` first draft from architecture §5 QA-1…QA-8: targets for perfor … |
| T002 | back |  | L+ | 2.5 | 1.3 |  | Write tests (route template labels, no raw IDs, `unmatched` fallback, status classes), then imp … |
| T003 | back |  | M | 0.9 | 0.4 |  | Wire metrics into core-api and core-worker composition roots, add a cardinality test that runs … |
| T004 | ai |  | M+ | 1.3 | 0.7 |  | Fill AI metric gaps on `:9091` (classify latency histogram per level, LLM calls/cost counters i … |
| T005 | devops |  | M+ | 1.3 | 0.7 |  | Add a Compose observability profile (`deploy/compose/observability/`: Prometheus scraping inter … |
| T006 | devops |  | M+ | 1.3 | 0.7 |  | Create the reference environment `perf/env/compose.perf.yaml` (CPU/memory limits, fake LLM 400 … |
| T007 | devops |  | data | 1.5 | 0.8 |  | Write seeders `perf/k6/seed/` (1,000 devices with pre-minted tokens via a perf-only CLI subcomm … |
| T008 | devops |  | M+ | 1.3 | 0.7 |  | Run the baseline at 10/50/100/200 VUs × 3 repetitions + 30-min soak at 50 VUs on the reference … |
| T009 | back |  | M | 0.9 | 0.4 |  | Write a conformance test that the catalog GETs honour the already-sealed `ETag` / `If-None-Matc … |
| T010 | back |  | M | 0.9 | 0.4 |  | Profile under 100 VUs: pprof CPU/heap per endpoint, `pg_stat_statements` top-10, `EXPLAIN (ANAL … |
| T011 | back | US3 | L | 1.8 | 0.8 |  | Write tests (hit, miss, version bump on publish deletes keys, 304 on matching `If-None-Match`, … |
| T012 | back | US3 | L | 1.8 | 0.8 |  | Write query-count tests, then remove N+1 in spaces detail, admin templates, and sync pull (join … |
| T013 | back | US3 | M+ | 1.3 | 0.7 |  | Add indexes found in T010 as separate migrations with EXPLAIN before/after recorded in the repo … |
| T014 | back | US3 | L | 1.8 | 0.8 |  | Write tests (TTL, invalidation in the push after-commit hook), then add the 60 s Redis cache fo … |
| T015 | back | US3 | M | 0.9 | 0.4 |  | Server tuning with evidence: pgx pool sizing, HTTP timeouts, gzip for JSON > 1 KB, `automaxproc … |
| T016 | ai | US3 | M | 0.9 | 0.4 |  | Optimize the AI hot path found in T010 (e.g. embedding batching, connection reuse to pgvector, … |
| T017 | back |  | M | 0.9 | 0.4 |  | Go micro-benchmarks (`testing.B`) for `kernel/money.Allocate`, LWW compare, skeleton PII gate, … |
| T018 | devops |  | M | 0.9 | 0.4 |  | Implement `perf/report/build.py` (uv, matplotlib) producing comparison charts and tables betwee … |
| T019 | back |  | M | 0.9 | 0.4 |  | Run the after-suite (same matrix as T008) and write `docs/performance/report.md`: per-endpoint … |
| T020 | back |  | M | 0.9 | 0.4 |  | Finalize `docs/architecture/nfr.md` with measured values and links to evidence (rubric #49, SC- … |
| T021 | back |  | M+ | 1.3 | 0.7 |  | Write `docs/architecture/design-patterns.md`: Repository + Repository Factory, Unit of Work, Tr … |
| T022 | back |  | M | 0.9 | 0.4 |  | Update `README.md` links and `specs/RUBRIC-COVERAGE.md` rows #44, #45, #46, #48, #49, #50, #51 … |

</details>

<details><summary>021-rubric-closeout — 13 tasks</summary>

| Task | Domain | Story | Size | Careful h | Trust h | Gate | Title |
|---|---|---|---|--:|--:|:-:|---|
| T001 | design |  | design | 3.0 | 1.5 |  | Build the Figma component library page from Receipt tokens (colors, type, 0 px corners): button … |
| T002 | design |  | design | 8.7 | 2.9 |  | Build frames for S01–S16, M01–M10 (420 px) and A01–A03 (1440 px) plus c01–c08 states from the a … |
| T003 | design |  | design | 3.0 | 1.5 |  | Wire prototype flows: onboarding → dashboard → review queue → ledger → detail/split; manual ent … |
| T004 | back |  | M+ | 1.3 | 0.7 |  | Write `docs/architecture/c4/workspace.dsl` (System Context, Container incl. mobile app, core-ap … |
| T005 | back |  | M | 0.9 | 0.4 |  | Add `alt`/`opt`/`break` error branches to the existing §7 sequence diagrams (7.1 parse failure … |
| T006 | back |  | M | 0.9 | 0.4 |  | Add new sequence diagrams: §7.0 phone OTP login (CAPTCHA missing/invalid, rate-limited, wrong c … |
| T007 | devops |  | M | 0.9 | 0.4 |  | CI check that every Mermaid block in `docs/architecture/*.md` renders (mermaid-cli in Docker) a … |
| T008 | devops |  | M | 0.9 | 0.4 |  | Extend `scripts/planning/github_issues_sync.py` and `jira_sync.py` to include features 012–021 … |
| T009 | back |  | L | 1.8 | 0.8 |  | Write tests, then add `WithIsolation(level)` to the UoW and `tx_retry.go` (retry SQLSTATE `4000 … |
| T010 | back |  | M+ | 1.3 | 0.7 |  | Write `tests/integration/concurrency_test.go`: 1,000 parallel iterations of competing sync push … |
| T011 | devops |  | M | 0.9 | 0.4 |  | Verify Swagger UI at `https://api-staging.${DOMAIN}/docs` (staging `APP_ENV`), try-it-out works … |
| T012 | back |  | M | 0.9 | 0.4 |  | Final rubric audit: walk #1–#62 in `docs/grading-rubric.md`, confirm each definition-of-done bu … |
| T013 | back |  | M | 0.9 | 0.4 |  | Prepare the demo script `docs/demo/rubric-walkthrough.md` mapping each rubric item to where it … |

</details>
