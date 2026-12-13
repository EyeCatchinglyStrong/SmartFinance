---

description: "Task list for 012-budgets-recurring"
---

# Tasks: Budgets, Threshold Alerts & Recurring Payments

**Input**: `specs/012-budgets-recurring/`

**Prerequisites**: 003 drift schema and repositories, 004 kit (`ReceiptProgressBar`, `AmountField`, `JalaliPeriod`), 007 categories + M01, 008 ledger write hook, 011 `notifications` table + M05 renderer.

**Tests**: Required.

**Sprint**: 3. Branch `sprint3/feat/app-budgets` from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S10 Budget & Limits | `docs/design-system/screens/s10_budget_limits.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M05 budget alert card | `m05_notifications_modal.{html,png}` | APPROVED (2026-11-06) |
| c09 Budget limit editor | `c09_budget_editor.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c10 Recurring slip | `c10_recurring_slip.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c11 S10 empty state | `c11_budget_empty.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [x] T001 [design] Create `docs/design-system/screens/c09_budget_editor.{html,png}` (sheet: category rows with `AmountField`, add via M01, remove, save/cancel, subtree-conflict error), `c10_recurring_slip.{html,png}` (S10 section: merchant, cadence, typical amount, next date, confirm/dismiss, «انجام نشده» state), and `c11_budget_empty.{html,png}`; offline fonts, inline SVG, `lang="fa"` RTL, 0 px corners, Receipt tokens only, synthetic data; add catalog rows as Pending
- [ ] T002 [front] Write the drift migration test, then add tables `budgets`, `budget_alert_log`, `recurring_series` (schema step + snapshot `drift_schemas/drift_schema_v<next>.json`) and `BudgetRepository`/`RecurringRepository`; update `docs/architecture/data-model.md` §2 and the device ERD (FR-040)

---

## Phase 2: Foundational

- [ ] T003 [P] [front] Write tests (Farvardin 31-day, Mehr 30-day, Esfand leap/non-leap, 00:10 Tehran on the 1st, days-left inclusive), then implement `JalaliPeriod.month` and `periodYm` helpers if 004 does not already expose them (research R1)
- [ ] T004 [front] Write a 20-case fixture matrix (splits across two budgets, child category, transfer, soft-deleted, `needs_review`, income, back-dated, overflow branch), then implement `budget_spend_query.dart` as one drift custom select and assert index use via `EXPLAIN QUERY PLAN` (FR-002, SC-001, research R2)
- [x] T005 [P] [front] Write tests, then implement basis-point percent, status mapping (stable/warning/over), remaining, over amount, and daily allowance with the BigInt guard (research R3)

---

## Phase 3: User Story 1 - See my month (Priority: P1) 🎯 MVP

- [ ] T006 [US1] [front] Write tests for `budget_controller.dart` (`budgetMonthProvider(periodYm)`: totals over budgeted categories only, rows sorted by bp desc, over-budget banner list, last expense time, currency toggle)
- [ ] T007 [US1] [front] Write widget + golden tests against `s10_budget_limits.png` (populated, over-budget banner, warning, stable, «ثابت ماهیانه» stamp; empty state after c11 approval), then implement `budget_page.dart` replacing the 004 placeholder on `/budget`, with `?category=` scroll-to support (FR-001, FR-003)
- [ ] T008 [US1] [front] Performance test: 2,000 synthetic transactions in the month → S10 first frame < 300 ms on the reference emulator; record in quickstart "Measured" (SC-005)

---

## Phase 4: User Story 2 - Set and edit limits (Priority: P1)

- [ ] T009 [US2] [front] (Blocked by c09 approval) Write tests (effective-from row on change, history preserved, subtree conflict blocked, limit ≤ 0 rejected), then implement `budget_editor_sheet.dart` with M01 category picking and `AmountField` (FR-010)

---

## Phase 5: User Story 3 - Threshold alerts (Priority: P1)

- [ ] T010 [US3] [front] Write a property test (200 randomized ingest/edit/re-classify/restart events → each (budget, period, threshold) alerts at most once; past months never alert), then implement `budget_alert_evaluator.dart` with `INSERT OR IGNORE` on `budget_alert_log` and the M05 row in one drift transaction (FR-020, SC-002, research R4)
- [ ] T011 [US3] [front] Wire `BudgetAlertEvaluator.onLedgerWrite` into the 006 ingestion batch, 008 manual entry/edit/delete, and 007 re-classification write paths; integration test that a synthetic SMS crossing 80% produces exactly one alert
- [ ] T012 [P] [US3] [front] Write tests with a fake plugin, then implement `core/notifications/local_notifier.dart` (`budget_alerts` channel, foreground-only permission request, deep link `/budget?category=`) and the S10 master switch bound to `app_settings.budget_alerts_enabled` (FR-021, FR-022, research R5)
- [ ] T013 [P] [US3] [front] Add ARB keys and the M05 renderer case for `budget_threshold` (80% and 100% copy per the approved M05 card, «مشاهده بودجه» action); golden test against `m05_notifications_modal.png`

---

## Phase 6: User Story 4 - Recurring payments (Priority: P2)

- [ ] T014 [US4] [front] Write tests (weekly/monthly/yearly seeds, jitter within tolerance, amount outliers, < 3 occurrences ignored, dismissed re-suggested only after > 25% change, missed after 5 days; 500-transaction false-positive check), then implement `recurring_detector.dart` running in an isolate above 1,000 rows, scheduled on app open (≤ 24 h) and after ingestion (FR-030, SC-003, research R6)
- [ ] T015 [US4] [front] (Blocked by c10 approval) Write widget + golden tests, then implement `recurring_slip.dart` on S10 with confirm/dismiss and the «ثابت ماهیانه» stamp propagation to category rows (FR-031)

---

## Phase 7: Polish

- [ ] T016 [front] Patrol E2E `integration_test/budget_test.dart`: create 3 budgets → ingest synthetic SMS crossing 80% → M05 card → «مشاهده بودجه» → S10; record SC-004 timing
- [ ] T017 [P] [front] Network guard test: run the budget suite with a fake HTTP client that fails on any call; 0 requests (FR-041)
- [ ] T018 [P] [front] Update `docs/design-system/SCREEN_CATALOG.md` usage notes and `specs/RUBRIC-COVERAGE.md` (#11 E2E flow added)

---

## Dependencies & Execution Order

```text
T001 (design) ∥ T002 → T003–T005 → US1 (T006–T008) → US2 (T009 after c09) ∥ US3 (T010–T013) → US4 (T014; T015 after c10) → Polish
```

016 syncs `budgets` (not `budget_alert_log`). 014 may read `recurringSeriesProvider`.

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 004 kit (`ReceiptProgressBar`, `AmountField`, `JalaliPeriod`) | Sprint 1 front | Until the 004 kit widget you need is on `main`, build and test the non-UI parts first (repositories, providers, controllers, queries). UI tasks start when the widget merges; don't fork kit widgets locally. |
| 008 ledger write hook (`onLedgerWrite`) | Sprint 1 front | Define `LedgerWriteObserver` in 012 (T010) and register it; 008's write paths call the observer list. If 008 isn't merged, test T010 by calling the evaluator directly; T011 wires it once 008 lands. |
| c09–c11 mockups | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:012-budgets-recurring`; milestone `012 budgets-recurring`.
- Merchants in fixtures are public brand names with synthetic amounts; no real SMS bodies.
