---

description: "Task list for 009-accounts"
---

# Tasks: Accounts & Cards Manager

**Input**: `specs/009-accounts/`

**Prerequisites**: 003 `AccountRepository`, 004 kit (`BankCardSlip`), 006 bundle (`banks[].bins`), 008 `computedBalanceProvider`, `ledger?account=` route, M08.

**Tests**: Required.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S07 Accounts & Cards | `docs/design-system/screens/s07_accounts_cards.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M09 Add & Edit Card | `m09_add_card_modal.{html,png}` | **PENDING RE-APPROVAL** (003 T001), so T007 and T009 are blocked |
| Empty state | c03 cards variant (004) | PENDING in 004 |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Foundational

- [ ] T001 [front] Write the migration test v2 → v3, then add `archived_at` to the drift `accounts` table (schema step v3, snapshot `drift_schemas/drift_schema_v3.json`) and `archive(id)`/`unarchive(id)` plus `includeArchived` to `AccountRepository` (FR-030)
- [ ] T002 [P] [front] Write tests, then implement `lib/features/accounts/luhn.dart` and `bin_lookup.dart` (map built from the active bundle on activation; all bundle BINs for the 6 MVP banks resolve) (FR-010, SC-004)
- [ ] T003 [P] [front] Write tests, then implement `lib/core/settings/hide_balances_provider.dart` and make 004 `AmountText` render `••••••` when it is on (S07, M08, S02) (FR-003)

---

## Phase 2: User Story 1 - See all cards and wallets (Priority: P1) 🎯 MVP

- [ ] T004 [US1] [front] Write a 15-case balance test matrix (reported only, computed only, both, archived, negative deposit, cash) for `accounts_controller.dart` (display balance + label, card-only total, header counts) (FR-002, SC-003)
- [ ] T005 [US1] [front] Write widget + golden tests against `s07_accounts_cards.png` (populated, hidden balances, empty c03, archived section collapsed), then implement `accounts_page.dart`: sections, `BankCardSlip`s with primary/active stamps, «آخرین پیامک» relative time, hide toggle, «ویرایش نام» → `accountEdit`, «گردش کارت» → `ledger?account=<id>`, add button (FR-001)

---

## Phase 3: User Story 2 - Add / edit card (Priority: P1)

- [ ] T006 [US2] [front] Write tests for the M09 controller: normalization of Persian/Latin digits and separators, Luhn states, BIN detection and unknown-BIN bank picker, upsert by (bank, kind, last4), single primary, edit mode read-only number, stored columns limited to the allowed set (FR-010–FR-012)
- [ ] T007 [US2] [front] (Blocked by M09 re-approval) Write widget + golden tests against the re-approved `m09_add_card_modal.png`, then implement `account_edit_sheet.dart` (live preview slip, 5 color tokens, `AmountField` starting balance, primary toggle, save/cancel; sensitive-input settings and controller cleared on dispose per research R2) (FR-011)
- [ ] T008 [US2] [front] Write `test/features/accounts/pan_leak_test.dart`: after adding cards with synthetic numbers, scan the DB file contents (decrypted test DB), captured logs, and a fake Sentry transport for the full 16-digit strings; 0 matches (SC-002)

---

## Phase 4: User Story 3 - Cash wallets (Priority: P2)

- [ ] T009 [US3] [front] (Blocked by M09 re-approval; reuses its layout) Write tests, then implement cash wallet create (kind `cash`, alias, initial balance ≥ 0) and `cash_adjust.dart` «تنظیم موجودی» creating an adjustment `manual`/`other` transaction for the difference (FR-020)

---

## Phase 5: User Story 4 - Archive / delete (Priority: P3)

- [ ] T010 [US4] [front] Write tests, then add archive (accounts with transactions) and soft delete (without) actions to S07's overflow, with the archived section and exclusion from M08 (`accountsProvider(includeArchived: false)`) (FR-030)

---

## Phase 6: Polish

- [ ] T011 [front] Patrol E2E `integration_test/accounts_test.dart`: add card → appears in S07 and M08 → «گردش کارت» opens a filtered S04; record SC-001 timings in quickstart "Measured"
- [ ] T012 [P] [front] Confirm every screen uses only kit widgets with goldens per state (token guard) (FR-040)

---

## Dependencies & Execution Order

```text
T001–T003 → US1 (T004–T005) → US2 (T006, T008; T007 after re-approval) → US3 (T009) → US4 (T010) → Polish (T011–T012)
```

008 must provide `computedBalanceProvider` and the `ledger?account=` route first. 011 consumes `accountsProvider` and `hideBalancesProvider`.

## Notes

- Issue export labels: `front` + `feature:009-accounts`; milestone `009 accounts`.
- Use only synthetic Luhn-valid numbers (generated in tests), never real cards.
