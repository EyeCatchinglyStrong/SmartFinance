---

description: "Task list for 014-analytics-export"
---

# Tasks: Analytics, Reports & Data Export

**Input**: `specs/014-analytics-export/`

**Prerequisites**: 003 drift + background-isolate opener, 004 kit (donut, bar chart, chips, compact formatter, Vazirmatn), 008 ledger, 011 spend rule, 013 T002 (c15 app menu mockup).

**Tests**: Required.

**Sprint**: 3. Branch `sprint3/feat/app-analytics` from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S13 Analytics & Reports | `docs/design-system/screens/s13_analytics_reports.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| c15 App menu | `c15_app_menu.{html,png}` (013 T002) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c17 Export states | `c17_export_states.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c18 PDF report template | `c18_pdf_report.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [x] T001 [design] Create `c17_export_states.{html,png}` (generating slip with progress, done slip with «ذخیره در فایل» / «اشتراک‌گذاری», failure via c04) and `c18_pdf_report.{html,png}` (A4 receipt-styled summary: header, totals, category table, trend) in `docs/design-system/screens/`; Receipt tokens, offline fonts, synthetic data; catalog rows Pending

---

## Phase 2: Foundational

- [ ] T002 [front] Write tests, then extract 011's spend predicate into a shared drift fragment `spendWhere()` and switch S02 (011) to it without behaviour change (golden + provider tests stay green) (research R2)
- [ ] T003 [P] [front] Write tests (Saturday-start week, season boundaries, year, week crossing Jalali year end, future anchor rejected), then implement `reports/period.dart` (research R1)
- [ ] T004 [P] [front] Write tests, then implement `export/cell_escape.dart` (`=`, `+`, `-`, `@`, tab, CR prefixed with `'`; numbers untouched) (research R4)

---

## Phase 3: User Story 1 - Period analytics (Priority: P1) 🎯 MVP

- [ ] T005 [US1] [front] Write a 16-case matrix (4 periods × 4 fixtures incl. splits, transfers, deletes, zero income), then implement `analytics_provider.dart` and `trend_buckets.dart` with SQL aggregates, savings bp, top-5 + «سایر» with largest remainder (FR-002, SC-001)
- [ ] T006 [US1] [front] Write widget + golden tests against `s13_analytics_reports.png` (month populated, week, season, year, empty c03, income 0), then implement `reports_page.dart` with chips and header swipe navigation (FR-001)

---

## Phase 4: User Story 2 - Excel and PDF (Priority: P1)

- [ ] T007 [US2] [front] Write content tests (sheet names, RTL flag, column order, int cells, ≥ 2^53 → text, Toman display column, escaped formula cells, sum equals provider total), then implement `xlsx_exporter.dart` (FR-010, SC-002)
- [ ] T008 [US2] [front] (Blocked by c18 approval) Write tests (page-1 raster golden, Vazirmatn embedded, no network), then implement `pdf_report_exporter.dart` (FR-011)
- [ ] T009 [P] [US2] [devops] Add a CI step to the mobile job: run the exporter test that writes sample XLSX/CSV into `build/exports/`, then `soffice --headless --convert-to csv` each file and fail on conversion errors (SC-002)

---

## Phase 5: User Story 3 - Full backup (Priority: P2)

- [ ] T010 [US3] [front] Write tests (allow-list only, `raw_messages` never present, schema_version, integer strings, UTF-8 BOM CSVs, PAN/raw-SMS/token scan → 0), then implement `backup_exporter.dart` (`exportJson()`, `exportZip()`) in an isolate; performance test 20k txns < 10 s (FR-012, SC-003, SC-004)

---

## Phase 6: Export UX & entry

- [ ] T011 [front] (Blocked by c17 approval) Write tests, then implement `export_runner.dart` (isolate, temp dir, 10-minute and on-start cleanup) and `export_sheet.dart` (progress, SAF save, share, error snackbar) (FR-013, research R7)
- [ ] T012 [front] (Blocked by c15 approval) Implement the c15 app menu sheet on the S02 top bar with route `/reports` (and entries for `/spaces`, `/settings`, `/privacy` that 013/015/017 fill) with golden tests (FR-020)

---

## Phase 7: Polish

- [ ] T013 [front] Patrol E2E `integration_test/reports_test.dart`: open S13 via c15 → switch periods → export XLSX → share sheet opens
- [ ] T014 [P] [front] Network guard test: whole feature suite with a failing HTTP client → 0 calls (FR-030)

---

## Dependencies & Execution Order

```text
T001 (design) ∥ T002–T004 → US1 (T005–T006) → US2 (T007, T009; T008 after c18) → US3 (T010) → T011 (after c17), T012 (after c15) → Polish
```

017 S15 uses `BackupExporter.exportJson()` (T010).

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 004 kit (donut, bar chart, chips) | Sprint 1 front | Until the 004 kit widget you need is on `main`, build and test the non-UI parts first (repositories, providers, controllers, queries). UI tasks start when the widget merges; don't fork kit widgets locally. |
| c15, c17, c18 mockups | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:014-analytics-export`; milestone `014 analytics-export`.
- Fixtures: synthetic amounts and public merchant brand names only.
