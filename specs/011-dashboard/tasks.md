---

description: "Task list for 011-dashboard"
---

# Tasks: Master Dashboard & In-App Notifications

**Input**: `specs/011-dashboard/`

**Prerequisites**: 004 (shell, kit, currency provider), 005 (lock), 006 (notifications from ingestion, bundle service), 007 (`reviewBannerProvider`), 008 (`ledgerProvider`, `computedBalanceProvider`), 009 (`accountsProvider`, `hideBalancesProvider`), 010 (`cryptoTotalProvider`).

**Tests**: Required.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S02 Dashboard | `docs/design-system/screens/s02_dashboard.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M05 Notifications | `m05_notifications_modal.{html,png}` | APPROVED (2026-11-06) |
| Dashboard empty state | c03 dashboard variant (004 T003) | PENDING in 004, so T006's empty state is blocked |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Foundational — providers (TDD)

- [ ] T001 [front] Write `test/features/dashboard/fixtures/dashboard_expected.json` + a 20-case matrix test, then implement `net_worth_provider.dart` (non-archived bank/deposit display balances + cash + crypto IRR excluding unavailable, stale flag, int math) (FR-002, SC-001)
- [ ] T002 [P] [front] Write tests (month boundary on the 1st, only one/two categories, transfers/excluded/splits), then implement `month_spend_provider.dart` (Tehran Jalali month window, root grouping in SQL, top 3 + «سایر», largest-remainder percentages summing to 100) (FR-003)

---

## Phase 2: User Story 1 - One glance (Priority: P1) 🎯 MVP

- [ ] T003 [US1] [front] Write widget + golden tests against `s02_dashboard.png` (populated, hidden balances, stale crypto, Toman mode), then implement `dashboard_page.dart` as independent slivers: net-worth slip with breakdown lines, last bank sync (hidden if none), month spend + 4 bars (budget line hidden, FR-005), recent 5 rows + «مشاهده همه (N قلم)», bottom nav (FR-001, FR-004, US1 AS1–AS5)
- [ ] T004 [US1] [front] Wire `ReceiptTopBar`: lock button → 005 (`/lock` when enabled, PIN setup when not), «ریال | تومان» toggle → `currencyModeProvider`, bell → `notifications` route with `watchUnreadCount()` badge (FR-006, US4 AS1–AS2)
- [ ] T005 [US1] [front] Add a perf + live-update patrol test `integration_test/dashboard_test.dart` (2,000 seeded txns; first frame < 500 ms; `adb emu sms send` with S02 open → update < 1 s) (FR-020, SC-002)
- [ ] T006 [US1] [front] (Blocked by c03 dashboard approval in 004) Implement the dashboard empty state with «اجازه دسترسی» (when SMS isn't granted, → S01 permission flow) and «ثبت دستی» (→ S06); golden (US1 AS6)

---

## Phase 3: User Story 2 - Review banner (Priority: P1)

- [ ] T007 [US2] [front] Write widget + golden tests (count > 0, count 0 hidden), then add the review banner slice bound to 007 `reviewBannerProvider` with «بررسی و تأیید» → `review` route and live update after triage (FR-004, US2 AS1–AS3)

---

## Phase 4: User Story 3 - Notifications M05 (Priority: P2)

- [ ] T008 [P] [US3] [front] Add ARB keys `notif_<kind>_title/body` (fa + en) for `review_needed`, `income_received`, `template_updated` and write tests, then implement `notification_renderer.dart` (kind → icon/ink/action, params formatted by `formatMoney` in the current mode) (FR-010)
- [x] T009 [US3] [front] Write widget + golden tests against `m05_notifications_modal.png` (items, empty), then implement `notifications_sheet.dart` (unread count header, newest first, mark visible read on open, «پاک کردن همه» dismiss-all, actions only to `review` and `txnDetail`) (FR-010, US3 AS1–AS3)
- [x] T010 [US3] [front] Add the `template_updated` hook in 006 `bundle_service.dart` (one notification per activated version) with a test (FR-011, US3 AS4)

---

## Phase 5: Polish

- [ ] T011 [P] [front] Confirm goldens for every S02/M05 state listed in FR-021 and the token guard pass
- [ ] T012 [front] Usability check with 3 teammates for SC-003 and record results in `specs/011-dashboard/quickstart.md` "Measured"
- [x] T013 [P] [back] Update `specs/RUBRIC-COVERAGE.md` row #11 (dashboard E2E) and #1/#64 notes (approved prototype linkage S02 ↔ M04/M05)

---

## Dependencies & Execution Order

```text
T001–T002 → US1 (T003–T006) → US2 (T007) → US3 (T008–T010) → Polish
```

Slices can be built against fake providers before 007–010 merge; integration tests need them merged.

## Notes

- Issue export labels: `front` + `feature:011-dashboard`; milestone `011 dashboard`.
