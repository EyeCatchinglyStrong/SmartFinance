# Feature Specification: Master Dashboard & In-App Notifications

**Feature Branch**: `011-dashboard` (implementation on `sprint1/feat/app-dashboard`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: "Implement S02 and its dependencies." Planning decision (2026-11-06): M05 (notifications sheet) and M04 (lock, built in 005) are in scope; S02's top-bar lock button and bell connect to them.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S02 `docs/design-system/screens/s02_dashboard.{html,png}`; M05 `m05_notifications_modal.{html,png}`.
- **Receipt design-system elements used**: `ReceiptTopBar` (lock, currency toggle, bell + `CountBadge`), `ReceiptSlip`, `AmountText` (Display), `LeaderRow`, `ReviewCard`-style banner, `ReceiptProgressBar`, `LedgerRow`, `SectionHeader`, `ReceiptTapeNav`, `ReceiptSheet` (M05), `EmptySlip` (c03 dashboard variant), `StaleBanner`.
- **Design-system additions required**: Dashboard empty state, added to 004's c03 mockup task (pending there).
- **Human designer approval**: S02 Approved (2026-10-31), M05 Approved (2026-11-06); c03 pending in 004.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

S02 is the app's home: one glance at total wealth (bank + cash + crypto), what needs attention (review queue), where the money went this month, and the latest transactions. M05 collects in-app alerts produced by ingestion (006), classification (007), and template updates. Everything is computed on the device from providers built in 005–010. This feature composes them and adds the alert center.

## Clarifications

### Session 2026-11-06

- Q: How is «تراز کل مالی» (net worth) computed? → A: Σ non-archived bank/deposit display balances (009 rule: reported, else computed) + Σ cash wallet balances + crypto total in IRR (010, excluding unavailable assets). The two breakdown lines on S02 show banks (named by bank) and the crypto portfolio. Cash is included in the bank line's total in Sprint 1, as the mockup has no separate cash line.
- Q: The mockup shows «سقف بودجه: ۷۵٪», but budgets (S10) are out of Sprint 1. What shows? → A: The budget line is hidden when no budgets exist, which is always in Sprint 1. The category bars still show.
- Q: Which categories appear in the spend bars? → A: The top 3 root categories by spend this Jalali month, plus «سایر مصارف» for the rest (4 bars, as approved), with percentages of the month's total spend (integer percent, largest-remainder so they sum to 100). Internal transfers and excluded rows don't count.
- Q: «آخرین همگام‌سازی بانکی» means? → A: The time of the latest captured bank message (`MAX(accounts.last_message_at)`). If none, the line is hidden.
- Q: Which M05 actions work in Sprint 1? → A: «بررسی صف بازبینی» → S03; «مشاهده جزئیات تراکنش» → S05. Actions targeting out-of-scope screens (budget, security settings) are not shown, because those notification kinds aren't produced in Sprint 1 (`budget_threshold`, `backup_completed`).
- Q: When is the M05 badge cleared? → A: Opening M05 marks visible items read («۴ پیام جدید ثبت شده است» counts unread before opening). «پاک کردن همه» dismisses all.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One glance at my finances (Priority: P1)

The user opens the app and sees S02: total wealth with bank and crypto breakdown, last bank sync, the review banner (if any), this month's spend with top categories, and the five latest transactions, in Rials or Tomans per their choice.

**Why this priority**: The home screen; every other screen is reached from here.

**Independent Test**: Seed accounts, crypto (fake prices), 3 months of transactions incl. transfers and reviews; compare every S02 number with reference computations, then toggle currency and hide balances.

**Acceptance Scenarios**:

1. **Given** data, **Then** S02 matches the approved layout: top bar (lock, «ریال | تومان» toggle, bell + badge), net-worth slip with breakdown lines, last sync, review banner, month spend with 4 category bars, recent 5 transactions, «مشاهده همه تراکنش‌ها (۴۲ قلم)», bottom nav.
2. **Given** the currency toggle, **Then** every amount on S02 (and the rest of the app) switches mode immediately, and the choice persists (004 provider).
3. **Given** hide balances on (009), **Then** S02 amounts are masked.
4. **Given** crypto prices are stale, **Then** the crypto line shows a small stale marker, and the total still includes the last known values.
5. **Given** a recent-transaction row tap, **Then** S05 opens; «مشاهده همه» opens S04.
6. **Given** no data at all, **Then** the dashboard empty state (c03) shows with actions to grant SMS access (if not granted) or add a manual entry.

---

### User Story 2 - Act on what needs attention (Priority: P1)

When transactions need review, S02 shows the AI banner («۳ تراکنش مبهم نیازمند بازبینی شماست» with the total amount); tapping «بررسی و تأیید» opens S03.

**Acceptance Scenarios**:

1. **Given** `needs_review` count > 0, **Then** the banner shows count and «مجموع نامشخص» (sum), from 007's `reviewBannerProvider`.
2. **Given** count = 0, **Then** the banner is hidden.
3. **Given** the banner tap, **Then** S03 opens; after triage, S02 updates live.

---

### User Story 3 - Notifications center (M05) (Priority: P2)

The user taps the bell and sees alerts newest first: reviews needed, income received (salary), parser template updated, with time and action buttons; they can clear all.

**Acceptance Scenarios**:

1. **Given** notifications, **Then** M05 matches the approved layout: unread count, items with icon/ink by kind, title, relative time, body rendered from ARB templates with params (amounts via the money formatter), action button.
2. **Given** M05 opens, **Then** visible items are marked read and the badge clears.
3. **Given** «پاک کردن همه», **Then** all are dismissed and the empty variant shows.
4. **Given** a `template_updated` event (006 bundle activation), **Then** a notification «قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه ۲)» is created (once per version).

---

### User Story 4 - Lock from the dashboard (Priority: P2)

The top-bar lock button locks the app immediately when the lock is on, or starts PIN setup (005) when off.

**Acceptance Scenarios**:

1. **Given** the lock is enabled, **When** the lock button is tapped, **Then** M04 shows immediately.
2. **Given** the lock is disabled, **Then** the 005 PIN setup flow starts.

### Edge Cases

- Month boundary: «هزینه‌های این ماه» uses the Tehran-local Jalali month; on the 1st with no spend yet, bars show an empty variant (no division by zero).
- Only one or two categories with spend: show only those bars (no «سایر» if empty).
- Negative net worth (overdrawn deposits): shown with a minus sign in the debit ink.
- Very large totals: 004 `AmountText` overflow rules.
- Data changes while S02 is open (SMS arrives): S02 updates live via reactive providers, with no full-screen flicker.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: S02 MUST implement the approved layout with kit widgets only, as the `/dashboard` branch of the 004 shell.
- **FR-002**: A `netWorthProvider` MUST combine 009 account balances (non-archived), cash wallets, and 010 `cryptoTotalProvider` per the clarification, with integer math, plus a stale flag.
- **FR-003**: A `monthSpendProvider` MUST compute this Jalali month's spend (debits, excluding internal transfers, excluded and deleted rows, splits expanded by category), the top 3 roots + «سایر», and integer percentages that sum to 100 (largest remainder), using 008 queries.
- **FR-004**: The review banner MUST use 007 `reviewBannerProvider`; the recent list MUST use 008 `ledgerProvider` (limit 5) and the total count.
- **FR-005**: The budget line MUST be hidden when no budgets exist (always in Sprint 1).
- **FR-006**: The top bar MUST wire the lock button to 005 (`appLockProvider`), the currency toggle to 004's provider, and the bell to M05 with the unread count from 003 `NotificationRepository.watchUnreadCount()`.
- **FR-010**: M05 MUST implement the approved layout, mark items read on open, support dismiss-all, render bodies from ARB templates + params, and route actions only to in-scope screens.
- **FR-011**: Feature 006's bundle activation MUST create a `template_updated` notification once per version (hook in 006 `bundle_service.dart`).
- **FR-020**: S02 MUST render its first frame from local data in < 500 ms on a mid-range device with 2,000 transactions, and update reactively.
- **FR-021**: Goldens for S02 (populated, review banner, no review, hidden balances, stale crypto, empty) and M05 (items, empty) at 420 px.

### Key Entities

No new tables. Reads `accounts`, `transactions`, `crypto_assets`, `notifications`, `app_settings` via providers from 005–010.

## Success Criteria *(mandatory)*

- **SC-001**: All S02 figures match reference computations in 100% of a 20-case fixture matrix (net worth, month spend, percentages, review sum).
- **SC-002**: S02 first frame < 500 ms with 2,000 transactions; live update within 1 s of a new SMS transaction.
- **SC-003**: A tester finds "how much did I spend this month" and "what needs review" in under 5 seconds each (usability test, 3 teammates).

## Assumptions

- 004 shell/kit/providers, 005 lock, 007 review banner, 008 ledger providers, 009 accounts + hide balances, and 010 crypto total exist; until each lands, S02 shows placeholders for that slice.
- Monthly % change of net worth (scope §4 S02) needs history snapshots, which are out of Sprint 1; it is not shown (the approved mockup doesn't show it either).
