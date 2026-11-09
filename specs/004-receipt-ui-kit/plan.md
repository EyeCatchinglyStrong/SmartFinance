# Implementation Plan: Receipt UI Kit (Flutter)

**Branch**: `004-receipt-ui-kit` (implementation on `sprint1/feat/app-receipt-ui-kit`, from `main` after 001; formatters can start before 003, `CategoryBadge`/currency provider need 003) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

Build `apps/mobile/lib/ui/receipt/`: about 35 widgets from DESIGN.md and the approved Sprint 1 mockups (catalog in [contracts/README.md](contracts/README.md)); pure-Dart money, Jalali, and crypto formatters with shared vectors; a 4-tab `StatefulShellRoute` shell with the full Sprint 1 route map and placeholders; a debug/staging gallery; and alchemist goldens at 420 px for every state. Five missing patterns (date picker, skeleton, empty, error/snackbar, Budget placeholder) get mockups and designer approval first. Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Dart / Flutter stable (001 pin)

**Primary Dependencies**: flutter_riverpod, go_router (001), `shamsi_date`, `material_symbols_icons`, `alchemist` (dev)

**Storage**: none (reads 003 `SettingsRepository`, `CategoryRepository`)

**Testing**: widget tests, alchemist goldens (1.0×, 1.3×), formatter unit tests with shared JSON vectors, coverage ≥ 85 % for `lib/ui/receipt/`

**Target Platform**: Android API 26+

**Project Type**: Mobile UI library + app shell

**Performance Goals**: `LedgerRow` builds in < 1 ms; ledger list at 60 fps with 1,000 rows (const constructors, no intrinsic sizing)

**Constraints**: Tokens only (Art. VII); RTL; INV-7 (int money in all widget APIs); offline fonts and icons; no unapproved patterns

**Scale/Scope**: ~35 widgets, 3 formatter modules, 21 named routes, 5 new mockups

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I tags | PASS | `[front]` widgets/shell; `[design]` 5 mockups + reviews; `[devops]` golden CI artifact |
| Art. II §2 contracts | PASS (N/A) | No REST/gRPC; widget and route contracts sealed in contracts/README.md |
| Art. VII §1.3 system-first | PASS | Kit is the system; token guard extended to kit |
| Art. VII §1.4 evolution | PASS | c01–c05 mockups + approval gate before widgets (FR-050/051) |
| Art. VII §2 design gate | PASS w/ gate | Existing components approved; new ones pending; M07/M09 pending re-approval does not block kit (dialog/card patterns also on approved S05/S07) |
| INV-7 | PASS | Widget APIs take `int` minor units; `Fraction(int,int)`; static float check |

## Project Structure

```text
docs/design-system/screens/c0{1..5}_*.{html,png}        # [design]
docs/design-system/SCREEN_CATALOG.md                    # new "Components & States" table
testdata/jalali-vectors.json
apps/mobile/
├── lib/core/format/{money.dart,jalali.dart,crypto_quantity.dart,digits.dart}
├── lib/core/settings/currency_mode_provider.dart
├── lib/ui/receipt/
│   ├── receipt.dart                       # barrel export
│   ├── surface/  text/  action/  input/  data/  container/  state/
│   ├── painters/{zigzag_clipper.dart,donut_painter.dart,progress_painter.dart}
│   └── util/{ltr_island.dart,modal_pages.dart}
├── lib/app/{routes.dart,shell.dart,placeholders.dart}
├── lib/features/budget/budget_placeholder_page.dart
├── lib/dev/gallery/                        # compiled only with SF_GALLERY
└── test/{core/format,ui/receipt,ui/receipt/goldens,ui/receipt/reconstruction,app}/
```

## Implementation Phases

1. Design additions c01–c05 (parallel with everything else; gates state widgets and date picker).
2. Formatters + vectors (TDD).
3. Surfaces, text, actions, inputs, data, containers (TDD + goldens), in catalog order.
4. Shell + route map + Budget placeholder (after c05).
5. State widgets + date picker (after approvals).
6. Gallery, S04 reconstruction, CI golden artifact.

## Risks

| Risk | Mitigation |
|---|---|
| Golden flakiness across OSes | alchemist CI goldens only, fonts bundled, run on Linux in CI |
| Designer approval delays for c01–c05 | Those widgets are last; screens use placeholders behind an interface until approved |
| Persian shaping differences vs Chrome mockups | Side-by-side review is about visual equivalence, not pixel identity (SC-002) |

## Complexity Tracking

None.
