# Implementation Plan: Ledger, Transaction Detail & Split, Manual Entry

**Branch**: `008-ledger` (`sprint1/feat/app-ledger`, from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only feature on the device ledger: S04 (paged, day-grouped drift query, chips, totals in SQL, FTS5 local search, NL search via the 007 endpoint), M06 filters, S05 detail editor with an integer-only split editor, M07 soft delete with undo + trash, M08 account picker, S06 manual entry (incl. internal transfer pairs), and a shared `computedBalanceProvider`. New mockup c08 (NL search state + trash). Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Dart/Flutter · **Primary Dependencies**: drift (FTS5), Riverpod, go_router, 004 kit · **Storage**: device tables (003) + derived `ledger_fts` · **Testing**: drift query tests vs reference SQL, widget/golden tests at 420 px, patrol e2e, perf overlay check · **Target Platform**: Android 26+ · **Project Type**: mobile feature · **Performance Goals**: first page < 300 ms, 60 fps at 2,000 rows · **Constraints**: INV-3 (all local), INV-7 (int-only money), privacy of search (query only) · **Scale/Scope**: 6 screens/modals, 1 new mockup

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I tags | PASS | `[front]` + `[design]` (c08) + `[back]` doc-only task for the data-model addition |
| Art. II §2 | PASS (N/A) | No new boundary; consumes sealed 007 search API |
| Art. VII design gate | PASS w/ gate | S04/S05/S06/M06/M08 approved; M07 re-approval and c08 pending → T024–T026, T013 blocked |
| INV-3/7 | PASS | local queries; int split math + shared allocate vectors |

## Project Structure

```text
apps/mobile/lib/features/ledger/{ledger_page.dart,ledger_controller.dart,ledger_query.dart,ledger_filter_sheet.dart,ledger_search.dart,nl_search.dart,trash_page.dart}
apps/mobile/lib/features/transaction/{transaction_detail_page.dart,detail_controller.dart,split_editor.dart,split_draft.dart,delete_flow.dart}
apps/mobile/lib/features/manual_entry/{manual_entry_page.dart,manual_entry_controller.dart}
apps/mobile/lib/features/accounts/account_picker_sheet.dart
apps/mobile/lib/data/local/{ledger_queries.dart,fts.dart,balances.dart}
testdata/money-allocate-vectors.json
docs/design-system/screens/c08_ledger_search_and_trash.{html,png}
```

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| FTS5 derived table | Instant search over thousands of rows with Persian normalization | `LIKE '%…%'` scans are slow and can't normalize |
