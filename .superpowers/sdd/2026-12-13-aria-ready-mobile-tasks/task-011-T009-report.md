# Task 011/T009 — M05 Notifications Sheet Report

**Branch/base:** `sprint1/feat/aria-ready-mobile-tasks` / `7034de3`

## Result

Implemented M05 as the registered root-level `notifications` modal. The sheet reads local notification rows, shows the unread count captured before its mark-read update, orders notifications newest first with a stable descending ID tie-break, marks only the eligible IDs in that opening snapshot read, follows later visible row updates, dismisses all active rows, and displays an empty state. The repository update is idempotent and accepts an injected clock.

The view renders supported typed records through `NotificationRenderer`. Review notifications can open only the review screen. Income notifications can open transaction detail only when a valid transaction ID is present. If `targetRoute` is explicit, only recognized in-scope intents keep the action; unrecognized explicit targets remove it. Malformed JSON, unsupported kinds, and invalid required parameters are omitted. No persisted route string is passed to GoRouter.

The Calm v2 sheet uses the approved M05 v2 treatment: top-rounded white surface, grabber, amber notification tile, close control, captured unread header, clear-all button, typed rows and action chips, empty state, and sticky primary CTA. Persian and English M05 chrome strings live in `notifications_sheet_labels.dart`; alert copy continues to come from the existing ARB-backed renderer. The Receipt v1 route remains clean through `ReceiptSheet`/`ReceiptSlip`. The bell and unread badge were left to T004.

## Files and decisions

- `notification_repository.dart`: added `NotificationDataSource`, stable active-row query/snapshot methods, injected timestamp clock, and `markIdsRead(ids)` constrained to active unread IDs. Empty and repeat calls are no-ops.
- `notifications_sheet.dart`: added async local provider seam and sheet. It reconciles the unread stream’s initial value against its row snapshot if the two reads race; the row snapshot is authoritative for the IDs captured and count displayed. The live row stream may show later arrivals, but they are not included in the opening mark-read set.
- `app_router.dart`: replaced only the M05 placeholder builder and retained `ModalBottomSheetPage<void>` and its root navigator behavior.
- `notifications_sheet_labels.dart`: localized M05 title, unread count, controls, empty/error text, and footer.
- `notifications_sheet_test.dart`: added repository and router/widget coverage plus four goldens.
- `specs/011-dashboard/tasks.md`: checked T009 after the acceptance evidence passed.

The task brief asks for the existing M05 v2 asset. The inspected Figma S02 node had no M05 artwork, so the populated/empty fixtures use the approved repository reference `docs/design-system/screens/m05_notifications_modal_v2.{html,png}`. Test rows are synthetic. Unsupported persisted kinds are intentionally omitted and therefore are not marked read; Sprint 1 does not produce those kinds. If one exists, its unread count can remain until clear-all or another handling path acts on it.

## TDD evidence

**RED:** Temporarily restored the `notifications` route builder to its original `_KitPlaceholderSheet`, then ran:

```powershell
flutter test --no-pub test/features/dashboard/notifications_sheet_test.dart --plain-name "opening captures unread count"
```

The test failed at the unread header assertion: expected `۲ پیام جدید ثبت شده است`, found none. The placeholder route was then replaced with `NotificationsSheet` and the test went green.

**GREEN:**

```powershell
flutter test --no-pub test/features/dashboard/notifications_sheet_test.dart test/features/dashboard/notification_renderer_test.dart test/app/routes_test.dart
```

Result: **23 tests passed**, including the four golden variants, repository active-row order/tie behavior, idempotent captured-read updates, dismiss-all, newly arrived rows remaining outside the captured read set, malformed/unrecognized data, a blocked `/budget` target with no action, review navigation to `/dashboard/review`, and transaction navigation to `/ledger/txn-77` using the parsed ID.

The widget suite injects a deterministic in-memory data-source fake because native Drift I/O does not settle reliably inside Flutter widget-test FakeAsync. Repository SQL behavior remains covered with a real in-memory Drift database.

## Visual and quality verification

Goldens were generated with `--update-goldens` and then checked by a normal run without that flag:

- `notifications_sheet_populated_scale_1_0.png`
- `notifications_sheet_populated_scale_1_3.png`
- `notifications_sheet_empty_scale_1_0.png`
- `notifications_sheet_empty_scale_1_3.png`

They use the test helper’s 420 logical-pixel width and DPR 2.0. The 1.0x populated and empty PNGs were opened and visually inspected. These are Windows-rendered raster snapshots; cross-platform font/raster equivalence was not evaluated.

Other checks:

```powershell
dart format lib/core/l10n/notifications_sheet_labels.dart lib/features/dashboard/notifications_sheet.dart test/features/dashboard/notifications_sheet_test.dart
flutter analyze lib/features/dashboard/notifications_sheet.dart lib/data/local/repositories/notification_repository.dart lib/core/router/app_router.dart lib/core/l10n/notifications_sheet_labels.dart test/features/dashboard/notifications_sheet_test.dart
D:\Git\bin\bash.exe scripts/check-design-tokens.sh
git diff --check
```

Results: analysis reported **No issues found**; design token guard reported **no violations**; `git diff --check` was clean.

## Gaps

- No dedicated M05 focus-node restoration assertion was added. The route still uses the existing `ModalBottomSheetPage` that captures/restores opener focus, and the task-required route suite passes; M05 close-and-return behavior is exercised through the actual router.
- Unsupported or malformed rows are omitted rather than shown as non-actionable fallback rows. This preserves the typed-render-only rule. Unsupported active rows are not marked read because they are not displayed.
- The requested raster evidence is from Windows only.
