# Feature Specification: Analytics, Reports & Data Export

**Feature Branch**: `014-analytics-export` (implementation on `sprint3/feat/app-analytics`)

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope `docs/features-and-scope.md` §4 S13 (category donut, trends, export). 008 deferred export (CSV/PDF) to S13. S15's «دانلود نسخه کامل پشتیبان اطلاعات من (فایل محلی JSON)» reuses the JSON export from here. Roadmap: Sprint 3.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S13 `docs/design-system/screens/s13_analytics_reports.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `SectionHeader`, `ReceiptChipGroup` (period chips), `AmountText` (signed), `DonutChart` (004), `LeaderRow`, `ReceiptBarChart` (dashed bars), `ReceiptButton` (export rows with XLS/PDF/CSV stamps), c02 skeleton, c03 empty, c04 snackbar.
- **Design-system additions required**: (1) **c17 Export in-progress / done states** (progress slip, «ذخیره در فایل» vs «اشتراک‌گذاری» choice). (2) **PDF report template** (A4 receipt-styled summary page) mockup. (3) Entry from S02 via the c15 app menu (013 T002). Each needs approval.
- **Human designer approval**: S13 Approved (2026-10-31). c17, PDF template, c15: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Users want to see where their money went over a week, month, season, or year, and to take their data out in common formats for archiving or their own analysis. All computation and file generation happen on the device (INV-3); files leave the phone only when the user saves or shares them.

## Clarifications

### Session 2026-11-15

- Q: Which periods? → A: «هفتگی» (Jalali week, Saturday–Friday), «ماهانه», «فصلی» (Jalali season: months 1–3, 4–6, 7–9, 10–12), «سال». Default is the current month. The header shows the period name; horizontal swipe on the header slip moves to the previous/next period (no new visual element).
- Q: What counts as income and expense? → A: The same rule as 011 `monthSpendProvider`: non-deleted, non-transfer rows; expense direction for expenses (splits counted per split category), income direction for income. «پس‌انداز خالص دوره» = income − expense. «نرخ پس‌انداز» = `(income − expense) * 10000 / income` in basis points, shown as «—» when income is 0.
- Q: Category breakdown? → A: Root categories, top 5 by amount plus «سایر موارد متفرقه» for the rest. Percentages use largest remainder so they sum to 100.
- Q: Trend chart buckets? → A: Weekly bars for a month (4–5), monthly bars for a season (3) and year (12), daily bars for a week (7). Average = total / bucket count (floor). Compact labels («۱۱.۲ م») come from the 004 compact formatter.
- Q: What does each export contain? → A: **XLSX**: transactions in the selected period (sheet «تراکنش‌ها») and splits (sheet «تفکیک‌ها»): Jalali date, ISO time, amount in Rials, direction, category id and Persian label, scrubbed merchant name, account alias and last-4, note, tracking/reference code, status. **PDF**: the S13 summary for the period (totals, category table, trend). **CSV / JSON**: a full backup of all user tables (accounts, transactions, splits, user categories, rules, budgets, crypto wallets) with a schema version. Never included: raw SMS bodies (INV-1), full card numbers, secrets, tokens.
- Q: How are amounts written? → A: CSV/JSON: integer Rial strings (`amount_minor`). XLSX: integer number cells in Rials (exact below 2^53; values above are written as text and flagged). A display column in Toman is added for readability. No floating-point arithmetic in our code (INV-7).
- Q: Where do files go? → A: Generated into the app cache dir, then the user picks «ذخیره در فایل» (Android Storage Access Framework) or «اشتراک‌گذاری» (share sheet). Cache files are deleted after 10 minutes or on next app start.
- Q: Formula injection? → A: Any text cell starting with `=`, `+`, `-`, `@`, tab, or CR is prefixed with `'` in CSV and XLSX.
- Q: Import? → A: Out of scope (JSON format is versioned so import can come later).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See period analytics (Priority: P1)

**Independent Test**: Seed a synthetic Mehr with known totals; compare S13 against the mockup and the reference figures for each period chip.

**Acceptance Scenarios**:

1. **Given** the month chip, **Then** S13 shows «مجموع درآمد دریافتی», «مجموع هزینه‌های قطعی», «پس‌انداز خالص دوره», «نرخ پس‌انداز», the top-5 donut with labels and amounts, and the 4-week trend with average, matching the approved layout.
2. **Given** weekly, seasonal, or yearly chips, **Then** totals and bucket granularity follow the clarification.
3. **Given** a swipe on the header, **Then** the previous/next period loads; future periods are not reachable.
4. **Given** no transactions in the period, **Then** the c03 empty state shows and export rows are disabled.
5. **Given** income 0, **Then** savings rate shows «—».

---

### User Story 2 - Export to Excel and PDF (Priority: P1)

**Acceptance Scenarios**:

1. **Given** «خروجی اکسل استاندارد (.xlsx)», **Then** an XLSX with the two sheets is generated for the period, opens in LibreOffice/Excel with RTL sheets, and sums of the amount column equal S13's totals.
2. **Given** «گزارش خلاصه وضعیت مالی (PDF)», **Then** a one- or two-page A4 PDF in Persian (embedded Vazirmatn, RTL) per the approved template is generated.
3. **Given** a merchant name `=HYPERLINK(...)`, **Then** the cell is written as text with a leading `'`.
4. **Given** generation, **Then** the c17 progress state shows and the user chooses save or share.

---

### User Story 3 - Full backup as CSV / JSON (Priority: P2)

**Acceptance Scenarios**:

1. **Given** «پشتیبان‌گیری خام داده‌ها (CSV / JSON)», **Then** a ZIP with one CSV per table plus `backup.json` (all tables, `schema_version`, `exported_at`) is produced.
2. **Given** the S15 JSON backup action (017), **Then** the same JSON generator is used.
3. **Given** the export, **Then** a scan finds no raw SMS body text, no 16-digit card numbers, no tokens.

### Edge Cases

- 20,000 transactions all-time: backup generation runs in an isolate, < 10 s on the reference emulator, UI stays responsive.
- Storage full or SAF cancelled: c04 error/snackbar, temp file removed.
- Transactions in a foreign currency (none in MVP): exported with their own currency code; totals only sum IRR.
- Week crossing a month/year boundary: the weekly chip uses the Jalali week containing today.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: S13 MUST implement the approved layout with period chips, header swipe navigation, totals, donut, trend, and export rows, using 004 kit widgets.
- **FR-002**: `analyticsProvider(period)` MUST compute totals, savings bp, top-5 + other with largest-remainder percents, and trend buckets via SQL aggregates, integer-only.
- **FR-010**: `XlsxExporter` MUST write the two sheets with the listed columns, RTL sheet direction, integer Rial cells (text above 2^53), a Toman display column, and formula-injection escaping.
- **FR-011**: `PdfReportExporter` MUST render the approved template with embedded fonts and no network access.
- **FR-012**: `BackupExporter` MUST write CSV-per-table + `backup.json` (versioned) in a ZIP, excluding `raw_messages`, secrets, and any full PAN.
- **FR-013**: Exports MUST run in a background isolate and offer SAF save or share; temp files MUST be deleted after 10 minutes or at next start.
- **FR-020**: Route `/reports` MUST be reachable from the c15 app menu.
- **FR-030**: No network calls are made by this feature.

### Key Entities

No new tables. Reads `transactions`, `transaction_splits`, `accounts`, `taxonomy_categories`, `user_categories`, `rules`, `budgets`, `crypto_wallets`.

## Success Criteria *(mandatory)*

- **SC-001**: S13 figures match the reference computation in 100% of a 16-case matrix (4 periods × 4 fixtures).
- **SC-002**: XLSX amount column sums equal S13 totals in 100% of fixtures; files open without repair prompts in LibreOffice (CI smoke via `soffice --headless --convert-to csv`).
- **SC-003**: 0 raw SMS bodies, full PANs, or tokens in any export (scan test).
- **SC-004**: Full backup of 20,000 transactions in < 10 s on the reference emulator.

## Assumptions

- 004 provides donut and bar chart widgets and compact number formatting; 011's spend rule is reusable; 013 T002 delivers the c15 menu mockup.
