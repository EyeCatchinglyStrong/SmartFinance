# ADR-0016: Adopt Calm money (v2) as the primary UI design system alongside Receipt (v1)

- **Status:** Accepted
- **Date:** 2026-12-10
- **Deciders:** Mohammad Yavari (Design & Product), Mobile Team
- **Supersedes / Superseded by:** —

## Context

SmartFinance v1 used the **Receipt Design System** (`ReceiptTokens`, `ReceiptTheme`, sharp 0px corners, warm paper `#F3F1EA`, carbon ink `#1E1E1A`, zigzag edges). While distinctive, user-facing polish for Sprints 4–6 requires a calmer, modern fintech aesthetic ("Calm money", Hesabchi v2) with soft light-indigo canvas (`#F4F5FA`), white rounded cards (`16px`–`22px` radii) with subtle elevation shadows, indigo primary (`#4F46E5`), pill buttons/chips, and a floating bottom navigation bar with a central voice-entry FAB.

All existing Sprint 1–3 golden tests and widget tests in `apps/mobile/test/` were authored against Receipt v1, so overwriting v1 in place would break existing golden baselines while feature teams are still wiring `P0-2` repositories.

## Decision

Adopt **Calm money (v2)** (`CalmTokens`, `CalmTheme`, `docs/design-system/screens/*_v2.{html,png}`) as the primary design system for SmartFinance mobile and admin mockups, while **preserving Receipt v1 intact** behind `AppDesignVersion` (`ThemeExtension<AppDesignExtension>` and `designVersionProvider`).

- `apps/mobile/lib/main.dart` launches the application in `AppDesignVersion.calmV2` by default.
- `ReceiptTheme.light()` and `ReceiptTokens` remain unchanged (`AppDesignVersion.receiptV1`) so all existing v1 tests and goldens continue to pass.
- Shared UI kit widgets in `apps/mobile/lib/ui/receipt/` inspect `context.isCalmV2` to render Calm money v2 geometry, colors, and shadows without breaking v1.
- Monetary invariants (`INV-7`: `int64` Rials, Toman display formatting, tabular Persian numerals) and privacy invariants (`INV-1`, `INV-2`) remain identical across both versions.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| A: Dual-theme `AppDesignVersion` (chosen) | Ships Calm v2 immediately in `main.dart`; zero broken v1 goldens; clean runtime/test switching | Small `context.isCalmV2` branches in shared kit widgets until v1 is retired |
| B: Overwrite `ReceiptTokens` / `ReceiptTheme` in place | No branching in kit widgets | Breaks 30+ existing v1 golden tests and prevents comparing v1 vs v2 |
| C: Duplicate every feature screen for v2 | Complete isolation | Doubles maintenance during `P0-2` repository wiring |

## Consequences

**Positive**
- All 55+ v2 mockups (`*_v2.{html,png}`) and the Flutter app share one token source (`CalmTokens`, `_v2.css`).
- Existing v1 test suites remain green without regenerating Sprint 1 goldens prematurely.
- New screens (Budget `012`, Spaces `013`, Voice `022`/`023`, Reports `014`) build directly against Calm v2.

**Negative / accepted trade-offs**
- Shared kit widgets carry a thin `isCalmV2` branch until Receipt v1 is deprecated post-demo.

## Revisit when

After the final demo / Sprint 6 freeze, decide whether to retire `AppDesignVersion.receiptV1` and remove the v1 branches from `ui/receipt/`.
