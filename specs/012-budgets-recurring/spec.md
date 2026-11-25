# Feature Specification: Budgets, Threshold Alerts & Recurring Payments

**Feature Branch**: `012-budgets-recurring` (implementation on `sprint3/feat/app-budgets`)

**Created**: 2026-11-15

**Status**: Draft

**Input**: "Generate tasks for the remaining features and scope." Scope source: `docs/features-and-scope.md` §3.5 Module 5 (category budgets, 80%/100% threshold alerts, recurring payment detection), screen S10, modal M05 (`budget_threshold` kind). Planning decision (2026-11-15): remaining features follow the §7 roadmap; this one targets Sprint 3.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S10 `docs/design-system/screens/s10_budget_limits.{html,png}`; M05 `m05_notifications_modal.{html,png}` (budget alert card); M01 `m01_category_picker_modal.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `SectionHeader`, `AmountText`, `ReceiptProgressBar` (dashed fill), `ReceiptStamp` («تخطی از سقف», «آستانه هشدار», «وضعیت پایدار», «ثابت ماهیانه»), `LeaderRow`, `ReceiptSheet`, `AmountField`, `ReceiptButton`, `EmptySlip`.
- **Design-system additions required**: (1) **c09 Budget limit editor sheet** («ویرایش سقف‌ها»: category row + `AmountField` + add-category via M01 + remove). (2) **c10 Recurring payments slip** on S10 (detected subscriptions/bills with next expected date, confirm/dismiss). (3) **c11 S10 empty state** (no budgets yet). None appear in an approved mockup, so each needs an HTML+PNG mockup and human approval first.
- **Human designer approval**: S10 Approved (2026-10-31), M05 Approved (2026-11-06). c09, c10, c11: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

The Budget tab is a placeholder (004 c05). Users want a monthly ceiling per category, a live view of what is left, and a warning before they overspend. Bills and subscriptions repeat on a cadence the app can detect from the ledger it already has. Everything runs on the device (INV-3); no budget data leaves the phone unless sync (016) is on.

## Clarifications

### Session 2026-11-15

- Q: What is the budget period? → A: The Jalali calendar month in Asia/Tehran. S10 shows «دوره مهر ۱۴۰۳ • ۷ روز تا پایان ماه».
- Q: Must limits be re-entered each month? → A: No. A budget is a standing monthly limit for a category, effective from a Jalali month until changed or removed. Changing a limit creates a new effective-from row, so past months keep their old limit.
- Q: What counts as spending? → A: Expense-direction transactions and expense splits in the category or its child categories, in the period, not soft-deleted, not transfers, with status `auto`, `needs_review`, or `confirmed`. Income and refunds don't reduce spending in MVP.
- Q: How are percent and daily allowance computed? → A: Integer math only (INV-7). Basis points `bp = spent * 10000 / limit` (floor), shown with one decimal. Daily allowance = `floor(remaining / days_left_including_today)`, 0 when over.
- Q: When do alerts fire? → A: Once per (budget, month, threshold) when spending first crosses 80% and 100%. Firing creates an M05 `budget_threshold` notification and, with permission, an Android local notification. Never for past months.
- Q: Can alerts be turned off? → A: Yes, the S10 master switch «اعلان‌های محلی آستانه بودجه» (default on).
- Q: How is a recurring payment detected? → A: On device, grouping expenses by `merchant_key`: ≥ 3 occurrences whose intervals fit a cadence (weekly 7±2 d, monthly 30±4 d, yearly 365±10 d) and amounts within ±10% of the median. Users confirm («ثابت ماهیانه») or dismiss; dismissed groups return only if the amount changes by > 25%.
- Q: Does the total include unbudgeted categories? → A: No. «کل بودجه مصرف‌شده این ماه» sums spending over budgeted categories against the sum of their limits.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See my month against my limits (Priority: P1)

The user opens the Budget tab and sees total spent vs. total limit, remaining amount and daily allowance, a red banner if any category is over, and one row per budgeted category with progress, status stamp, remaining or over amount, and last expense time.

**Independent Test**: Seed 4 budgets and a month of synthetic transactions (splits, a transfer, a soft-deleted row, a child category) at a fixed clock; compare S10 against the mockup and the reference computation.

**Acceptance Scenarios**:

1. **Given** budgets and spending, **Then** S10 shows the period header, total spent, «از سقف کل … (۷۳.۶٪)», «مانده کل مجاز», «سهمیه روزانه», and rows sorted by percent descending, matching the approved layout.
2. **Given** a category at ≥ 100%, **Then** its row shows «تخطی از سقف» and «… ریال اضافه بر بودجه», and the banner «۱ دسته‌بندی از سقف بودجه عبور کرده است!» names it.
3. **Given** 80–99%, **Then** «آستانه هشدار»; below 80%, «وضعیت پایدار».
4. **Given** a split transaction with parts in two budgeted categories, **Then** each part counts toward its own category only.
5. **Given** no budgets, **Then** the c11 empty state shows with a create action.
6. **Given** the Toman/Rial toggle, **Then** all S10 amounts follow it.

---

### User Story 2 - Set and edit limits (Priority: P1)

**Acceptance Scenarios**:

1. **Given** the c09 editor, **When** the user adds «خوراک و سوپرمارکت» with 10,000,000 Rials, **Then** a budget effective from the current month is stored and S10 updates immediately.
2. **Given** a limit change mid-month, **Then** the current month uses the new limit and previous months keep theirs.
3. **Given** a parent category with a budget, **When** the user adds a child already covered, **Then** the editor blocks it (one budget per category subtree) with an explanation.
4. **Given** a zero or negative limit, **Then** save is disabled with an inline error.

---

### User Story 3 - Get warned at 80% and 100% (Priority: P1)

**Acceptance Scenarios**:

1. **Given** spending crosses 80% after a new SMS transaction, **Then** in the same ingestion pass one M05 «هشدار سقف بودجه ماهانه» card and one Android notification appear.
2. **Given** spending crosses 100%, **Then** a second (100%) alert appears.
3. **Given** a threshold already alerted this month, **Then** no duplicate appears, even after restart or re-classification.
4. **Given** «مشاهده بودجه», **Then** S10 opens scrolled to that category.
5. **Given** the master switch is off, **Then** no alerts are created.
6. **Given** notification permission denied, **Then** only the M05 card appears.

---

### User Story 4 - Recurring payments (Priority: P2)

**Acceptance Scenarios**:

1. **Given** 4 monthly synthetic subscription charges of similar amount, **Then** the c10 slip lists the merchant, cadence «ماهانه», typical amount, and next expected date.
2. **Given** confirm, **Then** the item shows «ثابت ماهیانه», and its category row on S10 shows the same stamp.
3. **Given** dismiss, **Then** it disappears and returns only if the amount changes by > 25%.
4. **Given** a confirmed item 5 days past its expected date with no match, **Then** it shows «انجام نشده» (no alert in MVP).

### Edge Cases

- A transaction at 00:10 Tehran time on the 1st belongs to the new month (periods computed in Asia/Tehran, not UTC).
- Esfand in leap and non-leap years: days-left uses the real month length.
- Re-categorized out of a budget after an alert: the alert stays; re-crossing that month doesn't re-fire.
- Back-dated manual entry into a past month: figures update, no alert.
- Very large limits: int64 overflow guarded (BigInt branch).
- User category deleted: its budget is archived and shown under «غیرفعال» until removed.
- 2,000 transactions in a month: S10 first frame < 300 ms (SQL aggregate, not Dart loops).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `/budget` MUST replace the 004 placeholder with S10 built from 004 kit widgets per the approved layout.
- **FR-002**: Spending MUST be one SQL aggregate over `transactions` and `transaction_splits` for the period and category subtree under the clarification rules, integer-only.
- **FR-003**: S10 MUST show totals, remaining, daily allowance, over-budget banner, and per-category rows (bp percent, stamp, remaining/over, last expense time).
- **FR-010**: The c09 editor MUST create, change (new effective-from row), and remove budgets, enforce one budget per subtree, and reject limits ≤ 0.
- **FR-020**: `BudgetAlertEvaluator` MUST run after every ledger write batch (ingestion, manual entry, edit, re-classification) and fire at most once per (budget, period, threshold), recorded in `budget_alert_log`.
- **FR-021**: Alerts MUST create an M05 notification (`kind = budget_threshold`, params as minor-unit strings) and, with permission, an Android local notification deep-linking to `/budget?category=`.
- **FR-022**: `app_settings.budget_alerts_enabled` (default true) MUST gate FR-020/FR-021.
- **FR-030**: `RecurringDetector` MUST run on app open (≤ once per 24 h) and after ingestion, producing `recurring_series` rows; confirm/dismiss state MUST persist.
- **FR-031**: The c10 slip MUST list suggested and confirmed series with cadence, typical amount, next date, and actions.
- **FR-040**: New tables MUST come through a drift schema step with a migration test and be recorded in `docs/architecture/data-model.md` §2.
- **FR-041**: No budget, alert, or recurring data is sent to the network by this feature (INV-3). Sync of `budgets` is added by 016.

### Key Entities

- **budgets** (device): standing monthly limit per category, effective-from Jalali month.
- **budget_alert_log** (device): fired alerts, unique per budget/period/threshold.
- **recurring_series** (device): detected recurring merchant groups with cadence, typical amount, next date, user state.

## Success Criteria *(mandatory)*

- **SC-001**: Budget figures match the reference computation in 100% of a 20-case fixture matrix (splits, children, transfers, deletes, month edges, leap Esfand).
- **SC-002**: 0 duplicate alerts across a 200-event randomized ingestion replay (property test).
- **SC-003**: Recurring detection finds ≥ 90% of seeded series with ≤ 1 false positive per 500 synthetic transactions.
- **SC-004**: Setting up 3 budgets takes under 60 seconds (usability test, 3 teammates).
- **SC-005**: S10 first frame < 300 ms with 2,000 transactions in the month on the reference emulator.

## Assumptions

- 003 drift schema, 004 kit and Jalali helpers, 007 categories and M01, 008 ledger write paths with a post-write hook, and 011 M05 notifications exist.
- Android 13+ notification permission is requested only when alerts are first needed, not during onboarding.
