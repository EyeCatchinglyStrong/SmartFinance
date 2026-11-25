# Implementation Plan: Master Dashboard & In-App Notifications

**Branch**: `011-dashboard` (`sprint1/feat/app-dashboard`, from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only composition: S02 slivers bound to providers from 004–010, a new `netWorthProvider` and `monthSpendProvider` (integer math, largest-remainder percentages), top-bar wiring (lock, currency, bell), M05 notifications sheet with ARB-rendered bodies, and a 006 hook for `template_updated` alerts. Decisions are in [research.md](research.md).

## Technical Context

Dart/Flutter, Riverpod, drift · Testing: provider unit tests with fixture matrices, widget/golden, patrol · Performance: first frame < 500 ms at 2,000 txns · Constraints: INV-3, INV-7.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[front]` only |
| Art. VII | PASS w/ gate | S02/M05 approved; dashboard empty state (c03) pending in 004 |
| INV-7 | PASS | int sums, largest-remainder percents |

## Project Structure

```text
apps/mobile/lib/features/dashboard/{dashboard_page.dart,net_worth_provider.dart,month_spend_provider.dart,slices/*.dart}
apps/mobile/lib/features/notifications/{notifications_sheet.dart,notification_renderer.dart}
apps/mobile/lib/core/l10n/app_fa.arb (+ notif_* keys)
```

## Complexity Tracking

None.
