# Implementation Plan: Budgets, Threshold Alerts & Recurring Payments

**Branch**: `012-budgets-recurring` (`sprint3/feat/app-budgets`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only. New drift tables (`budgets`, `budget_alert_log`, `recurring_series`) in one schema step; a splits-aware SQL aggregate for period spending over the category subtree; S10 page and the c09 editor sheet; a post-write `BudgetAlertEvaluator` that writes M05 notifications and Android local notifications exactly once per threshold; a pure-Dart `RecurringDetector` with the c10 slip. Decisions are in [research.md](research.md).

## Technical Context

Dart/Flutter, drift, Riverpod, `flutter_local_notifications`, 004 kit and `JalaliPeriod` helpers · Storage: device only · Testing: unit (period math, bp rounding, detector), property (alert idempotency), migration test, widget/golden, patrol · Performance: S10 first frame < 300 ms at 2,000 txns/month · Constraints: INV-3, INV-7.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[front]` and `[design]` tasks, one tag each |
| Art. II §2 | PASS | No client/server contract change |
| Art. VII | PASS w/ gate | S10, M05 approved; c09, c10, c11 pending → their UI tasks blocked |
| INV-3/7 | PASS | Device-only; int64 + basis points |

## Project Structure

```text
apps/mobile/lib/features/budget/{budget_page.dart,budget_controller.dart,budget_editor_sheet.dart,budget_spend_query.dart,budget_alert_evaluator.dart,recurring_slip.dart}
apps/mobile/lib/features/recurring/{recurring_detector.dart,recurring_repository.dart}
apps/mobile/lib/core/db/tables/{budgets.dart,budget_alert_log.dart,recurring_series.dart}
apps/mobile/lib/core/notifications/local_notifier.dart
apps/mobile/drift_schemas/drift_schema_v<next>.json
docs/design-system/screens/{c09_budget_editor,c10_recurring_slip,c11_budget_empty}.{html,png}
```

## Complexity Tracking

None.
