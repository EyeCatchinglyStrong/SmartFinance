# Feature Specification: Receipt UI Kit (Flutter)

**Feature Branch**: `004-receipt-ui-kit` (implementation on `sprint1/feat/app-receipt-ui-kit`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "Shared Flutter widget library from DESIGN.md (slip, stamps, leader lines, chips, sheets, keypad, Jalali/Toman formatters) before screens, so the screen features don't each re-invent widgets." Planning decision (2026-11-06): the Budget tab stays in the bottom nav and opens a "coming soon" placeholder slip, which needs a new mockup and approval.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: Components are taken from the approved Sprint 1 screens in `docs/design-system/screens/` (S01–S09, S16, M01–M10) and `docs/design-system/DESIGN.md`. Reference artboard: `docs/design-system/reference/receipt-v1/components/Components.dc.html`.
- **Receipt design-system elements used**: All tokens (paper, ink, desk, six stamp inks, highlighter yellows, type scale, 4px spacing, 0px corners, zigzag edge, dashed/dotted/solid/double dividers) and the 5 named components in DESIGN.md (buttons, ledger row, review card, stamps, bottom navigation).
- **Design-system additions required**: Patterns used by Sprint 1 flows but missing from DESIGN.md and every mockup: (1) Jalali date-time picker sheet, (2) loading skeleton row, (3) empty-state slip, (4) inline error / snackbar, (5) Budget "coming soon" placeholder slip. Each needs an HTML+PNG mockup and human approval before its widget is built (Constitution Art. VII §1.4).
- **Human designer approval**: Approved for components drawn from existing approved screens. **Pending** for the five additions above.
- **Approver and date**: Mohammad Yavari, 2026-10-31 / 2026-11-06 (existing screens); additions: pending.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`. M07 and M09 are currently PENDING RE-APPROVAL (spec 003), but their components (dialog, card slip) also appear on other approved screens.

## Context

Seven screen features (005–011) each build Persian, right-to-left, receipt-styled UI. Without a shared kit, each would rebuild ledger rows, stamps, sheets, and the amount display slightly differently, and visual drift would cost rubric points (#8 design consistency) and review time. This feature turns DESIGN.md and the approved mockups into one tested Flutter widget library, a living gallery that shows every component and state, and shared formatters for money and Jalali dates. It adds no real app screens except the shell navigation and the Budget placeholder.

Users: frontend engineers (direct), app users (indirect, through consistent screens), the human designer (reviews the gallery).

## Clarifications

### Session 2026-11-06

- Q: What does the Budget tab do in Sprint 1? → A (user): It opens a Receipt-styled "coming soon" placeholder slip. A new mockup must be approved first.
- Q: Is there a dark theme? → A: No. Receipt is one fixed look (paper on a dark desk), as in every approved mockup. S14's theme selector is out of Sprint 1.
- Q: How are visual regressions caught? → A: Golden (screenshot) tests for every component state, rendered with the bundled fonts at a 420-px-wide phone frame (the same width as the mockup renders), compared in CI.
- Q: How is the kit shown to the designer? → A: An in-app gallery route, available in debug and staging builds only, listing every component with all states. CI also exports golden PNGs as a review artifact.
- Q: What accessibility bar applies? → A: Every interactive widget has a semantic label (Persian), a minimum 44×44 touch target, and works with text scale up to 1.3× without clipping. Color is never the only signal: stamps carry text, and debit/credit carry a sign.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Frontend engineer builds a screen from kit parts only (Priority: P1)

A frontend engineer building the ledger (S04) assembles it from kit widgets: paper slip, section header, ledger rows with leader lines, filter chips, amount display, bottom nav. They write no colors, fonts, borders, or spacing by hand, and the result matches the mockup.

**Why this priority**: This is the reason the kit exists. Features 005–011 depend on it.

**Independent Test**: Rebuild the static content of S04 in a test route using only kit widgets, render a golden at 420 px, and compare it side by side with `s04_ledger_history.png`. The token guard reports no violations.

**Acceptance Scenarios**:

1. **Given** the kit, **When** an engineer needs any element visible on S01–S09, S16, or M01–M10, **Then** a kit widget exists for it, or a documented composition of kit widgets does.
2. **Given** a screen built only from kit widgets, **When** the token guard (001) runs, **Then** it reports 0 hard-coded colors, radii, or font families outside the theme and kit.
3. **Given** a kit widget, **When** its golden test runs, **Then** it matches the approved baseline. Any visual change requires an updated baseline in the same PR, and the designer reviews it.
4. **Given** the app in Persian, **Then** every kit widget lays out right-to-left, uses Persian digits, and puts the minus sign of a debit on the side shown in the mockups (`۲۸۴,۰۰۰-`).

---

### User Story 2 - Money and dates display the same everywhere (Priority: P1)

Amounts show in Rials or Tomans (user setting) with Persian digits, grouping, and sign. Dates show in the Jalali calendar with relative labels («امروز», «دیروز») and Tehran time. Every screen uses the same formatter.

**Why this priority**: Money display errors are user-visible and erode trust. INV-7 must hold in the UI too: no floating-point math in display code.

**Independent Test**: Run the formatter test suites against the shared vectors from 001 plus new Jalali vectors.

**Acceptance Scenarios**:

1. **Given** 2,840,000 Rials, **When** shown in Rial mode, **Then** it reads `۲,۸۴۰,۰۰۰ ریال`. In Toman mode it reads `۲۸۴,۰۰۰ تومان`.
2. **Given** a debit, **Then** the sign shows as in the mockups (`۲۸۴,۰۰۰-`) with the debit ink color. A credit shows `+` with the green ink. Internal transfers show no sign, in teal.
3. **Given** a UTC timestamp of today in Tehran, **Then** the label is «امروز - ۲۴ مهر» style for group headers and `۱۰:۱۵` for row times. Yesterday reads «دیروز».
4. **Given** a timestamp at 23:30 UTC (03:00 next day in Tehran), **Then** it is grouped under the Tehran calendar day.
5. **Given** the currency setting changes, **When** any visible amount re-renders, **Then** every amount on screen switches within one frame, with no screen-specific code.
6. **Given** a crypto quantity string (`balance_raw`, `decimals`), **Then** it is shown with Persian digits and the right number of decimals (`۰.۰۳۴۲۰۰۰۰ BTC`) using string math, never floating point.

---

### User Story 3 - App shell navigation with the 4-tab receipt tape (Priority: P1)

The app has the receipt-tape bottom navigation (Dashboard, Transactions, Budget, Crypto) with the inverse-print active tab, a top bar pattern, and routes that later features fill in. Budget opens the approved "coming soon" slip.

**Why this priority**: All tab screens (008, 010, 011) plug into it. Building it once avoids route conflicts.

**Independent Test**: Launch the app, tap each tab, and check the active state, the back behavior, and that Budget shows the placeholder.

**Acceptance Scenarios**:

1. **Given** the shell, **When** the user taps a tab, **Then** that tab prints inverse (`[ داشبورد ]`), the others do not, and the tab's last scroll position is kept when returning.
2. **Given** the Budget tab, **When** tapped, **Then** the approved placeholder slip appears and nothing else happens.
3. **Given** a deep link route (e.g. `/ledger/<id>`), **When** opened, **Then** the correct tab is active and back returns to the tab root.
4. **Given** Android system back on a tab root other than Dashboard, **Then** the app goes to Dashboard. On Dashboard, the app goes to the background.

---

### User Story 4 - Designer reviews every component and state in one place (Priority: P2)

The designer opens the in-app gallery (debug/staging build) or the CI golden artifact and sees every component in all its states (default, pressed, disabled, focused, loading, empty, error, selected), next to the new patterns waiting for approval.

**Why this priority**: Keeps drift visible and gives the designer a concrete place to approve additions. The screens still work without it.

**Independent Test**: Open the gallery in a debug build; check that every widget in the kit catalog appears with each listed state. Download the CI golden artifact.

**Acceptance Scenarios**:

1. **Given** a debug or staging build, **When** the gallery route is opened, **Then** every catalog widget is listed, grouped as in the catalog, with all its states.
2. **Given** a production build, **Then** the gallery route does not exist.
3. **Given** a PR that changes a golden, **Then** CI uploads before/after PNGs as an artifact.

---

### User Story 5 - New patterns approved before they are built (Priority: P2)

The five missing patterns (Jalali date picker, loading skeleton, empty state, inline error/snackbar, Budget placeholder) get HTML+PNG mockups in the Receipt style, are approved by the designer, and only then become widgets.

**Why this priority**: The constitution forbids building unapproved visual patterns, and screens 006–011 need these states.

**Independent Test**: Check `SCREEN_CATALOG.md` for the five new entries with APPROVED status before the matching widget PRs merge.

**Acceptance Scenarios**:

1. **Given** each new pattern, **Then** an offline HTML mockup (local fonts, inline SVG, `lang="fa"`, tokens only) and a 420-px PNG exist in `docs/design-system/screens/` with a catalog entry.
2. **Given** a pattern not yet approved, **Then** its widget task is blocked.

### Edge Cases

- Very long merchant names (> 40 chars) in a ledger row: truncate with an ellipsis before the leader line. The amount never wraps or truncates.
- Amounts up to 19 digits (int64 max) must fit in the amount display without overflow (scale down one type step, then wrap the currency word to a second line).
- Mixed-direction text (Latin merchant «SNAPP*TRIP» or wallet addresses inside Persian rows): bidi isolation so punctuation and digits don't jump. Addresses always render LTR in Plex Mono.
- Text scale 1.3×: rows grow vertically, nothing clips, and the bottom nav labels stay on one line (shrink to fit).
- Zigzag edge on very short slips: still renders a full tooth pattern (no half teeth at the edges).
- A disabled primary button keeps a 2px border and visibly lower contrast, with a semantic "disabled" state for TalkBack.
- Jalali leap years (e.g. 1403 has 30 days in Esfand): the picker and formatter agree.

## Requirements *(mandatory)*

### Functional Requirements

**Foundations**

- **FR-001**: The kit MUST live in one package/folder (`apps/mobile/lib/ui/receipt/`) and expose a single import. It builds only on 001's `ReceiptTokens`/theme and adds no new tokens without design approval.
- **FR-002**: Spacing MUST use the 4px scale tokens (4, 8, 12, 16, 20, 24, 32, 48, 64), and layout MUST use the mobile grid (16px margins, 12px gutter).
- **FR-003**: Every widget MUST support RTL, Persian digits, text scale up to 1.3×, a 44×44 minimum touch target for interactive widgets, and Persian semantic labels.

**Components (catalog in contracts/README.md)**

- **FR-010**: Surfaces: paper slip (with optional zigzag top/bottom edge), desk background, section header (`[ عنوان ]` style), dividers (dashed section, dotted leader, 2px total, 3px double seal).
- **FR-011**: Text & money: amount display (sizes S/M/L/Display, sign, direction color, currency word, Rial/Toman aware), leader-line row (label … value), Jalali date/time labels, relative-day group header.
- **FR-012**: Actions: buttons (primary ink, secondary outline, destructive red, ghost/link, large bottom bar 56px), icon button, segmented toggle (e.g. ریال/تومان; هزینه/واریز/انتقال), filter chip, selectable chip, checkbox/radio rows, toggle switch.
- **FR-013**: Inputs: text field (label, helper, error, prefix/suffix), amount field with currency suffix, numeric keypad (S06 variant with `۰۰۰` key; PIN variant with delete), PIN dots (4), OTP boxes (5, auto-advance, paste), search field, Jalali date-time field + picker sheet (after approval).
- **FR-014**: Data display: ledger row (merchant, category badge, leader, amount, subtitle bank • time • card, optional AI-confidence stamp), review card (dashed blue, yellow tint), stamp (6 inks, rotation −6° to +5°, double border), category badge/icon, bank card slip (masked number, alias, last-reported balance, color token), progress bar (category spend, split allocation), donut chart (allocation %), confidence meter, badge counter (unread).
- **FR-015**: Containers: bottom sheet scaffold (title, close, scrollable body, sticky footer action; used by M01, M03, M05, M06, M08, M09, M10), confirm dialog (M07 style), top app bar (title, back, trailing actions: lock, currency toggle, bell with badge), receipt-tape bottom nav.
- **FR-016**: States (after approval): loading skeleton row and slip, empty-state slip (icon, title, body, optional action), inline error banner, snackbar with optional undo action (used by M07's undo), stale-data banner (S08 «بروزرسانی قیمت‌ها: ۱۵ دقیقه پیش – تازه‌سازی»).

**Formatters (pure Dart, no Flutter dependency)**

- **FR-020**: Money formatter: int64 Rials → display string in Rial or Toman mode with Persian digits, `,` grouping as in the mockups, sign placement, and Toman truncation toward zero. It MUST pass 001's `testdata/money-format-vectors.json`.
- **FR-021**: Jalali formatter: UTC → Asia/Tehran (fixed UTC+03:30, Iran has had no DST since 2022) → Jalali date with month names, weekday, relative labels (امروز/دیروز), and time `HH:mm` in Persian digits. It MUST pass a new shared vector file `testdata/jalali-vectors.json` (leap years, year boundaries, the 23:30 UTC edge).
- **FR-022**: Crypto quantity formatter: (`balance_raw` decimal string, `decimals`) → Persian-digit decimal string with configurable visible decimals and no floating point.
- **FR-023**: A `CurrencyDisplay` provider (Riverpod) MUST hold the Rial/Toman choice (persisted via 003 `SettingsRepository`), and every amount widget MUST read it.

**Shell & navigation**

- **FR-030**: The shell MUST provide the 4-tab receipt-tape nav using go_router `StatefulShellRoute` with branches `/dashboard`, `/ledger`, `/budget`, `/crypto`, each keeping its own navigation stack and scroll position.
- **FR-031**: `/budget` MUST show the approved "coming soon" placeholder slip.
- **FR-032**: The shell MUST define route names for every Sprint 1 screen and modal (S01–S09, S16, M01–M10) as constants, with placeholder pages, so features 005–011 replace placeholders without editing the router structure.

**Quality**

- **FR-040**: Every catalog widget MUST have a widget test (behavior: taps, semantics, states) and golden tests for each state, rendered with bundled fonts at 420 px width and text scales 1.0 and 1.3.
- **FR-041**: A gallery route (`/_gallery`) MUST exist only in debug and staging builds (compile-time flag) and list every widget and state.
- **FR-042**: The 001 token guard MUST also cover `apps/mobile/lib/ui/receipt/` except its token-reading code, so the kit itself uses only theme tokens.

**Design additions**

- **FR-050**: HTML+PNG mockups MUST be produced for: `c01_jalali_date_picker`, `c02_loading_skeleton`, `c03_empty_states`, `c04_error_snackbar`, `c05_budget_placeholder`, following `docs/guidelines/design-mockup-workflow.md` (offline, `lang="fa"`, Receipt tokens only, natural Persian copy, 0px corners), and registered in `SCREEN_CATALOG.md` in a new "Components & States" table as Pending.
- **FR-051**: The widgets in FR-016 and the date picker in FR-013 MUST NOT be merged before their mockup is approved by the human designer.

### Key Entities

- **Widget catalog entry**: name, group, source screen(s), states, golden files.
- **Display preferences**: currency mode (Rial/Toman), text scale (system).
- **Route map**: named routes for every Sprint 1 screen/modal, tab membership.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of distinct visual elements on the Sprint 1 approved screens map to a kit widget or composition (mapping table in contracts/README.md).
- **SC-002**: The S04 reconstruction golden is visually equivalent to `s04_ledger_history.png` in a side-by-side designer review (approved in the PR).
- **SC-003**: 100% of money and Jalali vectors pass, and the kit contains 0 floating-point operations on money (static check).
- **SC-004**: Every catalog widget has goldens for all listed states at 1.0× and 1.3×, and kit test coverage is ≥ 85%.
- **SC-005**: 0 token-guard violations in `lib/ui/` and `lib/features/` at merge.
- **SC-006**: All five new patterns are approved before their widgets merge (catalog evidence).

## Assumptions

- 001 provides tokens, theme, fonts (Plex Sans Arabic + Plex Mono), l10n (fa default), Riverpod + go_router, and the token guard. 003 provides `SettingsRepository`.
- Charts are drawn with `CustomPainter` (donut, progress) rather than a chart library, which keeps the 0px/ink look and avoids a dependency.
- Icons: Material Symbols (outlined) through the `material_symbols_icons` package, bundled offline, matching the icon names in the taxonomy. Bank logos are monogram letters in a square (as in the mockups), not real bank logos (trademark and offline reasons).
- Tehran time is fixed UTC+03:30 (Iran abolished DST in 2022). If that changes, the offset is one constant.
