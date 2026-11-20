# Implementation Plan: Settings & Security

**Branch**: `015-settings-security` (`sprint3/feat/app-settings`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Flutter-only composition: S14 page over existing providers (005 lock/auth, 009 hide balances, 011 currency), a timeout picker sheet, change-PIN flow reusing c06, a `syncStatusProvider` interface with an `unavailable` stub for 016 to implement, logout confirmation, and the version footer. One `[design]` copy correction (S14, M05) for accuracy against ADR-0008.

## Technical Context

Dart/Flutter, Riverpod, `package_info_plus`, `local_auth` (via 005) · Testing: widget/golden, controller tests with FakeClock, patrol · Constraints: secrets only via 005 secure storage.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[front]`, `[design]` |
| Art. II §2 | PASS | No contract change |
| Art. VII | PASS w/ gate | S14 needs re-approval after copy fix; c19 pending |
| Privacy copy | PASS w/ gate | «رمزگذاری سرتاسری» replaced (ADR-0008) |

## Project Structure

```text
apps/mobile/lib/features/settings/{settings_page.dart,settings_controller.dart,timeout_sheet.dart,change_pin_flow.dart,logout_sheet.dart,account_block.dart}
apps/mobile/lib/core/sync/sync_status_provider.dart   # interface + stub (016 implements)
docs/design-system/screens/{s14_settings_security,m05_notifications_modal}.{html,png} (copy edit), c19_lock_timeout.{html,png}
```

## Complexity Tracking

None.
