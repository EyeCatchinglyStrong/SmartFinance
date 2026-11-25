# Implementation Plan: Accounts & Cards Manager

**Branch**: `009-accounts` (`sprint1/feat/app-accounts`, from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only: S07 list with balance rules and the hide toggle, M09 add/edit with Luhn + BIN detection storing only BIN-6/last-4, cash wallets with adjustment transactions, archive/delete, and a drift schema step for `archived_at`. Decisions are in [research.md](research.md).

## Technical Context

Dart/Flutter, drift, Riverpod, 004 kit · Storage: device `accounts`, `transactions` · Testing: unit (Luhn, BIN, balances), migration v2→v3, widget/golden, patrol · Constraints: INV-2 (no PAN persistence), INV-7 · Scale: 2 screens.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[front]` only (+ `[back]` doc touch done in plan) |
| Art. VII | PASS w/ gate | S07 approved; M09 pending re-approval → M09 tasks blocked |
| INV-2/7 | PASS | FR-010, research R2; int math |

## Project Structure

```text
apps/mobile/lib/features/accounts/{accounts_page.dart,accounts_controller.dart,account_edit_sheet.dart,cash_adjust.dart,bin_lookup.dart,luhn.dart}
apps/mobile/lib/core/settings/hide_balances_provider.dart
apps/mobile/drift_schemas/drift_schema_v3.json
```

## Complexity Tracking

None.
