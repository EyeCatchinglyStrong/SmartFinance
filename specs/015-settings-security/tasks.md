---

description: "Task list for 015-settings-security"
---

# Tasks: Settings & Security

**Input**: `specs/015-settings-security/`

**Prerequisites**: 005 (`AppLockController`, `authStateProvider`, logout, c06 PIN flow), 009 `hideBalancesProvider`, 011 `currencyDisplayProvider`, 013 T002 / 014 T012 (c15 app menu).

**Tests**: Required.

**Sprint**: 3. Branch `sprint3/feat/app-settings` from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S14 Settings & Security | `docs/design-system/screens/s14_settings_security.{html,png}` | APPROVED 2026-10-31 → **PENDING RE-APPROVAL** after T001 copy fix; T004–T007 blocked |
| M05 backup card copy | `m05_notifications_modal.{html,png}` | **PENDING RE-APPROVAL** after T001 (016 uses it) |
| c19 Lock timeout picker | `c19_lock_timeout.{html,png}` (T001) | **PENDING** → T005 blocked |
| c15 App menu | 013 T002 | **PENDING** |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [ ] T001 [design] Replace «رمزگذاری سرتاسری» on S14 and the M05 backup card with copy accurate under ADR-0008 (research R3), re-render both PNGs, and create `c19_lock_timeout.{html,png}` (four options, current selected); set S14 and M05 catalog rows to Pending re-approval with a note

---

## Phase 2: Foundational

- [ ] T002 [front] Write tests (FakeClock: each timeout 0/30/60/300 s; change PIN with wrong current PIN counts toward cooldown; strong-biometric requirement), then add `setTimeout` and `changePin` to 005's `AppLockController` if missing (research R1)
- [ ] T003 [P] [front] Write tests, then add `core/sync/sync_status_provider.dart` (interface + `unavailable` stub) and `hide_balances_on_start` startup read in 009's provider (FR-010, FR-020, research R2)

---

## Phase 3: User Story 1 - Lock and biometrics (Priority: P1) 🎯 MVP

- [ ] T004 [US1] [front] (Blocked by S14 re-approval) Write widget + golden tests against the re-approved `s14_settings_security.png` (guest, signed-in, sync available), then implement `settings_page.dart` + `settings_controller.dart` on `/settings` (FR-001, FR-002)
- [ ] T005 [US1] [front] (Blocked by c19 approval) Write tests, then implement `timeout_sheet.dart` (FR-003)
- [ ] T006 [US1] [front] Write tests, then implement `change_pin_flow.dart` (current PIN or strong biometric → c06 set/confirm → success snackbar)

---

## Phase 4: User Story 2 - Display preferences (Priority: P1)

- [ ] T007 [US2] [front] (Blocked by S14 re-approval) Write tests (immediate currency switch on S02/S07/S10/S13; auto-hide cold start), then wire the segmented control and auto-hide switch (FR-010)

---

## Phase 5: User Story 3 - Account and sync (Priority: P2)

- [ ] T008 [US3] [front] Write tests, then implement `account_block.dart` (guest → S16; signed-in masked phone; sync row only when available) and `logout_sheet.dart` using 005 logout; remove the debug-menu logout entry (FR-020, FR-021)
- [ ] T009 [P] [US3] [front] Implement the S15 link row (`/privacy`, 017) and version footer via `package_info_plus` with a test (FR-030)

---

## Phase 6: Polish

- [ ] T010 [front] Patrol E2E `integration_test/settings_test.dart`: c15 → S14 → timeout 30 s → background → locked → unlock → change PIN → logout → guest
- [ ] T011 [P] [front] Persistence round-trip test for every S14 control across a simulated restart (SC-002)

---

## Dependencies & Execution Order

```text
T001 (design) ∥ T002–T003 → US1 (T004–T006, after re-approval) → US2 (T007) → US3 (T008–T009) → Polish
```

016 implements `syncStatusProvider`; 017 provides `/privacy`.

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 005 `AppLockController`, auth state | Sprint 1 front | If 005's lock controller isn't on `main`, T002 adds `setTimeout`/`changePin` behind the same provider name with tests; coordinate with 005's front owner. |
| 016 sync status | 016 front | Already decoupled: 015 ships the `syncStatusProvider` interface with an `unavailable` stub (T003). |
| S14 re-approval, c19 | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:015-settings-security`; milestone `015 settings-security`.
