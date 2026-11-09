---

description: "Task list for 008-ledger"
---

# Tasks: Ledger, Transaction Detail & Split, Manual Entry

**Input**: `specs/008-ledger/`. Consumes the sealed 007 `POST /v1/search/interpret`.

**Prerequisites**: 003 repositories, 004 kit + routes + c01 picker, 005 API client, 006 scrubber + `unlinkTransfer`, 007 M01 picker + `corrections.dart`.

**Tests**: Required. Query and editor tests first; goldens per screen state.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S04 Ledger | `docs/design-system/screens/s04_ledger_history.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M06 Filter | `m06_ledger_filter_modal.{html,png}` | APPROVED (2026-11-06) |
| S05 Detail & Split | `s05_transaction_detail_split.{html,png}` | APPROVED (2026-10-31) |
| M07 Delete | `m07_delete_confirm_modal.{html,png}` | **PENDING RE-APPROVAL**, so T020 is blocked |
| M08 Account Picker | `m08_account_picker_modal.{html,png}` | APPROVED (2026-11-06) |
| S06 Manual Entry | `s06_manual_entry.{html,png}` | APPROVED (2026-10-31) |
| c08 NL search + trash | `c08_ledger_search_and_trash.{html,png}` (T001) | **PENDING**, so T017 (smart-search UI) and T021 (trash) are blocked |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [ ] T001 [P] [design] Create `docs/design-system/screens/c08_ledger_search_and_trash.{html,png}`: (a) S04 with a sentence typed in search, the «جستجوی هوشمند» action, applied interpretation chips (e.g. «کافه و رستوران» «مهر ۱۴۰۵» «بیشتر از ۲۰۰ هزار تومان»), and the offline fallback notice; (b) trash list («سطل زباله») with rows showing «۱۲ روز تا حذف دائمی» and restore; Receipt tokens only; catalog row Pending
- [ ] T002 [P] [front] Write `testdata/money-allocate-vectors.json` (≥ 20 cases: odd totals, many parts, zero ratios, ties to earlier rows) and make the 001 Go `Allocate` test read it too (shared vectors)
- [ ] T003 [back] Add `ledger_fts` (FTS5 derived table, device only, owner 008) to `docs/architecture/data-model.md` §2 with columns and the trigger rules

---

## Phase 2: Foundational — queries & balances (TDD)

- [ ] T004 [front] Write `test/data/local/ledger_queries_test.dart` with a 40-case filter matrix (range presets, directions, multi-account, root vs leaf categories with split expansion, amount bounds in Rial/Toman, transfers/excluded/deleted handling) against reference SQL expectations, then implement `lib/data/local/ledger_queries.dart` (`LedgerQuery`, keyset paging 100, Tehran-day grouping in SQL, totals query) (FR-002, FR-003, SC-002)
- [ ] T005 [P] [front] Write tests, then implement `lib/data/local/fts.dart`: FTS5 `ledger_fts` creation in a drift migration step (schema v2 + migration test from the v1 snapshot), triggers, normalization shared with 006, a rebuild on taxonomy change, and the amount-digits query path (FR-010)
- [ ] T006 [P] [front] Write tests, then implement `lib/data/local/balances.dart` + `computedBalanceProvider(accountId)` (initial + credits − debits, excluding deleted; reported balance separate) (FR-060)

---

## Phase 3: User Story 1 - Browse and filter (Priority: P1) 🎯 MVP

- [ ] T007 [US1] [front] Write widget + golden tests against `s04_ledger_history.png` (populated, loading skeleton, empty, empty-search), then implement `lib/features/ledger/{ledger_controller.dart,ledger_page.dart}`: header count, quick chips (همه، این ماه، هزینه‌ها، واریزها، انتقال‌ها), filtered-spend strip, day-grouped sliver list of `LedgerRow`s, FAB → S06, row tap → `txnDetail` (FR-001, US1 AS1–AS3, AS5–AS7)
- [ ] T008 [US1] [front] Write widget + golden tests against `m06_ledger_filter_modal.png`, then implement `ledger_filter_sheet.dart`: presets, c01 custom range, direction, accounts (multi), categories via M01 roots (multi), amount range in the current mode → Rials, live match count, reset; filter state in a Riverpod notifier + route query params (FR-004, FR-005)
- [ ] T009 [US1] [front] Add a perf test `integration_test/ledger_perf_test.dart` (2,000 seeded rows via `scripts/dev/seed_ledger.dart`): first page < 300 ms, frame build times recorded (SC-001)

---

## Phase 4: User Story 6 - Account picker M08 (Priority: P1)

- [ ] T010 [US6] [front] Write widget + golden tests against `m08_account_picker_modal.png`, then implement `lib/features/accounts/account_picker_sheet.dart` (cards then cash wallets, masked numbers, current balance from `computedBalanceProvider` or reported balance, hide-balances, selection mark, «افزودن کارت…» → `accountEdit/new`, returns ID) (FR-050)

---

## Phase 5: User Story 3 - Detail & split (Priority: P1)

- [ ] T011 [P] [US3] [front] Write tests, then implement `lib/features/transaction/split_draft.dart` (int-only remainder, validity rules, equal split via allocate vectors) (FR-021, SC-003)
- [ ] T012 [US3] [front] Write widget + golden tests against `s05_transaction_detail_split.png` (single-category, split balanced, split unbalanced, transfer pair, manual source), then implement `transaction_detail_page.dart`, `detail_controller.dart`, `split_editor.dart`: read-only bank fields for captured sources, account (M08), category (M01, disabled when split), personal/business, note, provenance line, split rows with add/remove/equal split, remainder + progress, save via repositories in one transaction with 007 correction rules, discard confirmation, `?mode=split` entry, transfer unlink (FR-020, FR-021, FR-022, FR-023, US3 AS1–AS7)

---

## Phase 6: User Story 5 - Manual entry (Priority: P1)

- [ ] T013 [US5] [front] Write widget + golden tests against `s06_manual_entry.png` (clean, filled, validation error, transfer mode), then implement `lib/features/manual_entry/{manual_entry_controller.dart,manual_entry_page.dart}`: keypad `AmountField` (≤ 15 digits), Toman line, direction toggle, account(s) via M08, 6-category grid + «سایر موارد» → M01, c01 date-time (no future, ≤ 1 year back), note, save → `insertManual` (one row, or a linked pair for transfer) (FR-040, FR-041, US5 AS1–AS6)
- [ ] T014 [US5] [front] Patrol E2E `integration_test/manual_entry_test.dart`: offline expense, income, and transfer; verify totals unchanged by the transfer; record SC-004 timings from 3 teammates in quickstart "Measured"

---

## Phase 7: User Story 2 - Search (Priority: P2)

- [ ] T015 [P] [US2] [front] Write tests, then implement `lib/features/ledger/ledger_search.dart` (local FTS search box behavior, 250 ms debounce, Toman-aware amount digits) and wire it into S04 (FR-010)
- [ ] T016 [US2] [front] Write tests (fake API: success, 429, 503, offline; asserts the request body contains only `query/locale/today_jalali/taxonomy_version` and the query is scrubbed), then implement `nl_search.dart`: sentence-like heuristic (research R3), call `/v1/search/interpret`, map `LedgerFilter` → `LedgerQuery`, fallback with notice (FR-011, FR-012)
- [ ] T017 [US2] [front] (Blocked by T001 approval) Implement the smart-search UI state on S04 per c08(a): «جستجوی هوشمند» action, interpretation chips (removable), fallback notice; goldens
- [ ] T018 [US2] [front] Patrol E2E `integration_test/nl_search_test.dart` against the running stack with seeded data: 007 golden queries → expected row sets (SC-005); mitmproxy/OkHttp interceptor capture asserts no ledger fields leave (SC-006)

---

## Phase 8: User Story 4 - Delete, undo, trash (Priority: P2)

- [ ] T019 [P] [US4] [front] Write tests, then implement `lib/features/transaction/delete_flow.dart` (soft delete txn + splits, unlink transfer pair, undo restore within 5 s, all in one DB transaction) (FR-030)
- [ ] T020 [US4] [front] (Blocked by M07 re-approval in 003 T001) Implement the M07 dialog per the re-approved mockup with `ConfirmDialog` summary rows and wire it to `delete_flow.dart` from S05; goldens
- [ ] T021 [US4] [front] (Blocked by T001 approval) Implement `trash_page.dart` per c08(b) (S04 overflow entry, days-left label, restore) with goldens; FakeClock test that the 003 maintenance job purges after 30 days (US4 AS2–AS3)

---

## Phase 9: Polish

- [ ] T022 [P] [front] Run the token guard and a static float-money check over `lib/features/{ledger,transaction,manual_entry,accounts}/` (FR-061, SC-003)
- [ ] T023 [P] [back] Update `specs/RUBRIC-COVERAGE.md` rows #11 (ledger E2E flows), #60 (UI surface for semantic search)
- [ ] T024 [front] Run quickstart steps 1–6 and record results under "Measured" in `specs/008-ledger/quickstart.md`

---

## Dependencies & Execution Order

```text
T001 (design) ─────────────────────────────┐ gates T017, T021
Setup T002–T003 → Foundational T004–T006 → US1 (T007–T009) → US6 (T010) → US3 (T011–T012) → US5 (T013–T014)
                                                          → US2 (T015–T018, T017) → US4 (T019, T020, T021) → Polish
```

- M07 re-approval (003 T001) gates T020.
- 009 S07 «گردش کارت» uses `ledger?account=`; 011 uses `ledgerProvider` and `computedBalanceProvider`.

## Parallel Example

```bash
Task: "T005 FTS"   Task: "T006 balances"   Task: "T011 split draft"   Task: "T015 local search"   Task: "T019 delete flow"
```

## Implementation Strategy

MVP = queries + S04 + M08 + S05 (without delete) + S06. Then search, then delete/trash once the designs are approved.

## Notes

- Task IDs are not strictly in file order (T017, T020, T021 sit next to the stories they block). IDs are stable references for the issue export.
- Issue export labels: per tag + `feature:008-ledger`; milestone `008 ledger`.
