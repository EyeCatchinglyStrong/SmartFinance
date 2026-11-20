# Feature Specification: Settings & Security

**Feature Branch**: `015-settings-security` (implementation on `sprint3/feat/app-settings`)

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope §4 S14 (app lock, biometric, currency toggle, cloud sync). 005 built the lock, PIN, biometric, and logout but deferred their configuration UI to S14 (005 clarifications: auto-lock 60 s fixed in Sprint 1; logout via debug menu). Roadmap: Sprint 3.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S14 `docs/design-system/screens/s14_settings_security.{html,png}`; M04 `m04_app_lock_modal.{html,png}`; c06 PIN setup states.
- **Receipt design-system elements used**: `ReceiptSlip`, `SectionHeader`, `ReceiptSwitch`, `ReceiptSegmented` (Toman/Rial), `LeaderRow`, `ReceiptStamp` («پایگاه امن محلی»), `ReceiptButton`, `ReceiptSheet` (timeout picker).
- **Design-system additions required**: (1) **Copy correction on S14 and M05**: «رمزگذاری سرتاسری» (end-to-end) is not accurate under ADR-0008 (envelope encryption; the server can read amounts and categories for synced users). Replace with «رمزگذاری‌شده روی سرور» or similar, and re-approve S14 and M05. (2) **c19 Auto-lock timeout picker sheet** (بلافاصله، ۳۰ ثانیه، ۱ دقیقه، ۵ دقیقه). (3) c15 app menu entry (013 T002).
- **Human designer approval**: S14 Approved (2026-10-31) → **PENDING RE-APPROVAL** after the copy fix. M05 re-approval for the same copy. c19, c15: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Security and display preferences exist as providers (005 lock, 009 hide balances, 011 currency) but users can't change them. S14 is the single place for them, plus the account/sync status and a link to the privacy audit (S15, 017).

## Clarifications

### Session 2026-11-15

- Q: Which auto-lock options? → A: «بلافاصله پس از خروج» (0 s), 30 s, 60 s (default, matches 005), 5 min. Stored in `app_settings.app_lock_timeout_s`.
- Q: Changing the PIN? → A: Requires the current PIN (or strong biometric), then the c06 set + confirm flow. Wrong current PIN counts toward 005's cooldown.
- Q: Turning the lock off? → A: Requires the PIN (005 FR-022). Turning biometric on requires a strong enrolled biometric; if none, the switch explains why and stays off.
- Q: What does «پنهان‌سازی خودکار مانده در مکان عمومی» mean? → A: When on, balances start hidden on every app open (`hide_balances_on_start`); the eye icon still toggles them for the session (009 `hideBalancesProvider`).
- Q: What does the cloud sync block show before 016 ships? → A: Guest: a sign-in row leading to S16. Signed-in: the masked phone and «خروج / ورود مجدد». «آخرین همگام‌سازی موفق» and «همگام‌سازی اکنون» appear only when `syncStatusProvider` reports `available` (016).
- Q: What does logout do? → A: 005 FR-033 (revoke refresh family, erase tokens, guest mode, local data untouched), behind a confirmation sheet. «ورود مجدد» opens S16.
- Q: Theme selector? → A: Not in the approved mockup; out of scope (004: single fixed look).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Control app lock and biometrics (Priority: P1)

**Independent Test**: With FakeClock and a fake `local_auth`, toggle each setting on S14 and check behaviour via the 005 controller.

**Acceptance Scenarios**:

1. **Given** S14, **Then** the «امنیت و قفل برنامه» section shows the biometric switch, the current timeout, and «تغییر رمز عبور», matching the approved layout.
2. **Given** a timeout change to 30 s, **Then** backgrounding 31 s locks the app.
3. **Given** «تغییر رمز عبور», **Then** current PIN → new PIN → confirm; a mismatch shows the c06 error.
4. **Given** biometric on without a strong enrolled biometric, **Then** the switch stays off with an explanation.
5. **Given** lock off, **Then** the PIN is required first.

---

### User Story 2 - Display preferences (Priority: P1)

**Acceptance Scenarios**:

1. **Given** Toman/Rial segmented control, **Then** every amount in the app switches immediately (011 `currencyDisplayProvider`).
2. **Given** auto-hide on, **Then** a cold start shows masked balances on S02/S07/M08.

---

### User Story 3 - Account and sync status (Priority: P2)

**Acceptance Scenarios**:

1. **Given** a guest, **Then** the sync block offers sign-in to S16.
2. **Given** signed-in, **Then** «حساب پشتیبان متصل: ۰۹۱۲ ••• ۴۵۶۷» and «خروج / ورود مجدد» show; logout asks for confirmation and returns to guest mode with data intact.
3. **Given** 016 available, **Then** last sync time and «همگام‌سازی اکنون» show and trigger a sync.
4. **Given** «ممیزی حریم خصوصی …», **Then** S15 opens.
5. **Given** the footer, **Then** «هوش‌مالی • نسخه X.Y.Z» shows the real build version.

### Edge Cases

- Timeout change while a cooldown is active: cooldown is unaffected.
- Logout while offline: tokens erased locally; server revocation retried on next connect (005 behaviour).
- Text scale 1.3×: rows wrap; switches stay aligned to the leading edge in RTL.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Route `/settings` MUST implement S14 per the (re-approved) layout using 004 kit widgets, reachable from c15.
- **FR-002**: Security controls MUST call 005 `appLockProvider` APIs (`setEnabled`, `setBiometric`, `setTimeout`, `changePin`), never write secure storage directly.
- **FR-003**: Timeout options MUST be {0, 30, 60, 300} s via the c19 sheet.
- **FR-010**: The currency control MUST write `app_settings.currency_display`; the auto-hide switch MUST write `app_settings.hide_balances_on_start`, read at startup by 009's provider.
- **FR-020**: The account block MUST bind to 005 `authStateProvider` and 016 `syncStatusProvider` (stub returning `unavailable` until 016).
- **FR-021**: Logout MUST use 005's logout use case behind a confirmation sheet; the debug-menu logout entry is removed.
- **FR-030**: The version footer MUST come from `package_info_plus`.

### Key Entities

`app_settings` keys: `app_lock_timeout_s` (existing), `currency_display` (existing), new `hide_balances_on_start`.

## Success Criteria *(mandatory)*

- **SC-001**: 100% of lock-setting transitions in a 12-case matrix behave as 005's controller specifies.
- **SC-002**: Every S14 control round-trips through `app_settings` / secure storage and survives restart (widget + integration tests).
- **SC-003**: S14 copy contains no claim contradicting ADR-0008 (reviewed in the re-approval).

## Assumptions

- 005 exposes `appLockProvider` mutation APIs and logout; 009 and 011 expose hide-balances and currency providers; 016 later replaces the sync stub.
