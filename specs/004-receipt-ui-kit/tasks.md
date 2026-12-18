---

description: "Task list for 004-receipt-ui-kit"
---

# Tasks: Receipt UI Kit (Flutter)

**Input**: `specs/004-receipt-ui-kit/` (catalog and route map in `contracts/README.md`)

**Prerequisites**: 001 merged (tokens, theme, fonts, l10n, Riverpod + go_router, token guard). 003 `SettingsRepository` + `CategoryRepository` for T020/T027 (stub providers allowed until 003 merges).

**Tests**: Required (Art. VI). Each widget-group task writes widget tests and alchemist goldens (1.0× and 1.3×, 420 px) **first**, then the widgets.

**Organization**: By user story; one domain tag per task.

## Design Gate *(required before `[front]` work)*

- Existing components: source mockups are APPROVED (S01–S09, S16, M01–M06, M08, M10; Mohammad Yavari, 2026-10-31/2026-11-06). Each `[front]` task lists its source screens. Open the `.html` + `.png` in `docs/design-system/screens/` while building.
- New patterns c01–c05: `[front]` tasks T031–T035 are **blocked** until the matching `[design]` task (T001–T005) is approved in `SCREEN_CATALOG.md`.

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — design additions (start immediately, in parallel)

- [x] T001 [P] [US5] [design] Create `docs/design-system/screens/c01_jalali_date_picker.{html,png}`: bottom sheet with month header (Jalali month + year), weekday row (ش ی د س چ پ ج), day grid with today/selected/disabled states, time row (hour:minute), presets row (امروز، دیروز), confirm footer; offline, `lang="fa"`, Receipt tokens only, 0 px corners; render via the CLAUDE.md Chrome command
- [x] T002 [P] [US5] [design] Create `docs/design-system/screens/c02_loading_skeleton.{html,png}`: skeleton ledger rows (merchant bar, leader, amount bar) and a skeleton slip on paper, in faded ink, static (no animation in the PNG; note "subtle pulse 1.2 s" in the HTML)
- [x] T003 [P] [US5] [design] Create `docs/design-system/screens/c03_empty_states.{html,png}`: empty slips for the dashboard (welcome: waiting for the first bank SMS, with «ثبت دستی» and «اجازه دسترسی» actions), the ledger (first SMS / manual entry CTA), review queue («همه تراکنش‌ها بررسی شدند»), cards, and crypto, each with an inline-SVG line icon, title, body, optional action; natural Persian copy, no jargon
- [x] T004 [P] [US5] [design] Create `docs/design-system/screens/c04_error_snackbar.{html,png}`: inline error banner (red ink, retry) and snackbar on the desk edge (message + «بازگردانی» action for M07 undo, and a plain "saved" variant)
- [x] T005 [P] [US5] [design] Create `docs/design-system/screens/c05_budget_placeholder.{html,png}`: Budget tab body with a receipt slip «بودجه‌بندی به‌زودی» explaining the feature is coming, a stamp «به‌زودی» (purple), and the active `[ بودجه ]` tab in the nav
- [x] T006 [devops] Add a "Components & States" table to `docs/design-system/SCREEN_CATALOG.md` with rows c01–c05 (status **Pending**, assets linked); only the human designer changes them to APPROVED (FR-050) [SC-006]

---

## Phase 2: Foundational — formatters (blocks every amount/date widget)

- [ ] T007 [P] [front] Write `testdata/jalali-vectors.json` (≥ 30 cases per research R2: 1403-12-30 leap day, Nowruz 1404 boundary at 2025-03-20T20:30Z, 23:30 UTC rollover, 1399/1400 boundary, weekday names) and `apps/mobile/test/core/format/jalali_test.dart` against it (FR-021)
- [ ] T008 [P] [front] Write `apps/mobile/test/core/format/money_test.dart` against `testdata/money-format-vectors.json` (Rial and Toman modes, sign placement `۲۸۴,۰۰۰-` / `۸,۵۰۰,۰۰۰+`, neutral transfers, int64 max/min) and `crypto_quantity_test.dart` (`("3420000", 8)` → `۰.۰۳۴۲۰۰۰۰`, `("371000000", 6)` → `۳۷۱.۰`, `("0", 18)` → `۰`, max fraction trimming, huge wei strings) (FR-020, FR-022)
- [ ] T009 [front] Implement `apps/mobile/lib/core/format/{digits.dart,money.dart,jalali.dart,crypto_quantity.dart}` per contracts §2 (`shamsi_date` wrapped; Tehran +03:30 constant; Persian month/weekday names from ARB; integer and string math only) so T007–T008 pass [SC-003]
- [x] T010 [front] Implement `apps/mobile/lib/core/settings/currency_mode_provider.dart` (Riverpod `Notifier<CurrencyMode>` persisted via 003 `SettingsRepository` key `currency_display`, default `rial` per S02 mockup), with tests in `test/core/settings/currency_mode_provider_test.dart` (FR-023)
- [ ] T011 [front] Add alchemist + test font loading in `apps/mobile/test/flutter_test_config.dart` (bundled Plex Sans Arabic + Mono, 420 px phone frame, DPR 2, scales 1.0/1.3) and a `goldenTest` helper in `apps/mobile/test/helpers/golden.dart`; tag goldens `golden`

**Checkpoint**: Formatters are green and the golden harness is ready.

---

## Phase 3: User Story 2 - Money and dates display the same everywhere (Priority: P1)

**Goal**: Amount and date widgets (FR-011, FR-020–FR-023).

**Independent Test**: quickstart §1 + `AmountText`/`JalaliDateText` goldens.

- [ ] T012 [US2] [front] Write tests + goldens, then implement `lib/ui/receipt/text/{amount_text.dart,jalali_date_text.dart,leader_row.dart}` (`AmountText` sizes S/M/L/Display, debit red ink with trailing `-`, credit green `+`, neutral teal, int64 max scales down one step then wraps the unit; `LeaderRow` dotted leader, long-label ellipsis; `JalaliDateText` formats `dayHeader|time|dateTime|relative`); source screens S02, S04, S05, S07, M07, M10; switching `currencyModeProvider` re-renders all amounts in one frame (US2 AS5)

**Checkpoint**: Any screen can show money and dates correctly.

---

## Phase 4: User Story 1 - Build screens from kit parts only (Priority: P1) 🎯 MVP

**Goal**: The full component catalog (FR-001–FR-003, FR-010–FR-015, FR-040, FR-042).

**Independent Test**: quickstart §2–§3 (all catalog goldens + S04 reconstruction).

- [x] T013 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/surface/{receipt_slip.dart,desk_background.dart,section_header.dart,receipt_divider.dart}` and `painters/zigzag_clipper.dart` (8 px teeth, no half teeth per research R3); sources: all screens
- [ ] T014 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/action/{receipt_button.dart,receipt_icon_button.dart}` (variants primary/secondary/destructive/ghost × m/bar 56 px; pressed, disabled with semantic disabled state, loading); sources: S01, S03, S05, S06, S16, M07
- [ ] T015 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/action/{segmented_toggle.dart,receipt_chip.dart,check_row.dart,radio_row.dart,switch_row.dart}`; sources: S02 (ریال/تومان), S04 chips, S06 direction, S16 channel, M01, M06, M08
- [ ] T016 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/input/{receipt_text_field.dart,amount_field.dart,search_field.dart}` (`AmountField` holds `int` minor units, accepts Persian/Latin digits, groups while typing, shows the Toman equivalent line as in S06; `SearchField` debounce 250 ms); sources: S04, S05, S06, S09, S16, M01, M06, M09
- [ ] T017 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/input/{numeric_keypad.dart,pin_dots.dart,otp_boxes.dart}` (keypad `amount` variant with `۰۰۰`, `pin` variant with delete and biometric slot; `PinDots` 4 with error shake; `OtpBoxes` 5 with auto-advance, paste of `12345` or `۱۲۳۴۵`, LTR order); sources: S06, M04, S16
- [x] T018 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/data/{receipt_stamp.dart,category_badge.dart,confidence_meter.dart,count_badge.dart}` (stamp inks + rotation −6…+5°, 3 px double border, text always present; `CategoryBadge` resolves taxonomy ID → label/icon/color token via `taxonomyProvider`; confidence below 0.8 renders the "needs review" ink); sources: S02, S03, S04, S08, S09, M01, M10
- [ ] T019 [US1] [front] Tests + goldens, then `lib/ui/receipt/data/{ledger_row.dart,review_card.dart}` (`LedgerRow` per contracts §1 incl. long merchant ellipsis, Latin merchant in `LtrIsland`, AI stamp, transfer neutral, needs-review marker; `ReviewCard` dashed 2 px blue, `#F6EBB4` token background, single-suggestion and multi-choice P2P variants with action slots); sources: S02, S03, S04; depends on T012, T018
- [ ] T020 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/data/bank_card_slip.dart` (bank monogram square, alias, masked number in Persian digits, last-reported balance, primary stamp, cash-wallet variant, `color_token` from the 5 M09 swatches; never a holder name); sources: S07, M08, M09
- [ ] T021 [P] [US1] [front] Tests + goldens, then `lib/ui/receipt/data/{receipt_progress_bar.dart,donut_chart.dart}` and `painters/{progress_painter.dart,donut_painter.dart}` (`Fraction(int,int)` inputs; over-100 % state in red; donut segments from int minor values, labels with %); sources: S02, S05, S08
- [ ] T022 [P] [US1] [front] Implement `lib/ui/receipt/util/{ltr_island.dart,modal_pages.dart}` (bidi isolation helper; `ModalBottomSheetPage<T>` and `DialogPage<T>` for go_router) with tests
- [x] T023 [US1] [front] Tests + goldens, then `lib/ui/receipt/container/{receipt_sheet.dart,confirm_dialog.dart,receipt_top_bar.dart}` (`ReceiptSheet` title/subtitle/close/scroll body/sticky footer, max height 90 %, drag handle absent per mockups; `ConfirmDialog` with summary leader rows and destructive confirm; `ReceiptTopBar` with lock, currency toggle, bell + `CountBadge` actions); sources: M01, M03, M05, M06, M07, M08, M09, M10, S02; depends on T013, T014, T022
- [ ] T024 [US1] [front] Write `lib/ui/receipt/receipt.dart` barrel export and extend `scripts/check-design-tokens.sh` to scan `lib/ui/` and `lib/features/` (allow-list: `lib/core/theme/`) (FR-001, FR-042) [SC-005]
- [ ] T025 [US1] [front] Write `test/ui/receipt/reconstruction/s04_test.dart`: rebuild the static S04 content (header, chips, total strip, two day groups with the five mockup rows) using only kit widgets; golden at 420 px; attach the golden next to `s04_ledger_history.png` in the PR for designer review (SC-002) [SC-001]
- [ ] T026 [US1] [front] Add a widget-coverage gate `make mobile-coverage` failing if `lib/ui/receipt/**` + `lib/core/format/**` coverage < 85 % (SC-004)

**Checkpoint**: The catalog is complete except the gated state widgets.

---

## Phase 5: User Story 3 - App shell with the receipt-tape nav (Priority: P1)

**Goal**: Shell, route map, Budget placeholder (FR-030–FR-032).

**Independent Test**: quickstart §4.

- [x] T027 [US3] [front] Tests + goldens, then `lib/ui/receipt/container/receipt_tape_nav.dart` (4 tabs, inverse print `[ داشبورد ]` for active, labels shrink-to-fit at 1.3×, semantics "tab 1 of 4"); source: S02, S04, S08 nav
- [ ] T028 [US3] [front] Write `test/app/shell_test.dart` (tab switch keeps each branch's stack and scroll; deep link `/ledger/<id>` activates tab 1 and back returns to `/ledger`; Android back on a non-Dashboard tab root → Dashboard; on Dashboard → app backgrounded) and `test/app/routes_test.dart` (every route name in contracts §3 resolves; sheets/dialogs use modal pages)
- [ ] T029 [US3] [front] Implement `lib/app/{routes.dart,shell.dart,placeholders.dart}` with `StatefulShellRoute.indexedStack` (branches `/dashboard`, `/ledger`, `/budget`, `/crypto`), every Sprint 1 route from contracts §3 pointing to a neutral placeholder page (kit `ReceiptSlip` + route name) that features 005–011 replace, and a no-op `redirect` hook for 005
- [x] T030 [US3] [front] Implement `lib/features/budget/budget_placeholder_page.dart` exactly per approved `c05_budget_placeholder` (blocked by T005 approval) with a golden test (FR-031)

**Checkpoint**: Navigation skeleton is ready for 005–011.

---

## Phase 6: User Story 5 - New patterns, built after approval (Priority: P2)

**Goal**: State widgets + date picker (FR-013 picker, FR-016, FR-051).

**Independent Test**: quickstart §6 + goldens.

- [ ] T031 [US5] [front] (Blocked by T002 approval) Tests + goldens, then `lib/ui/receipt/state/{skeleton_row.dart,skeleton_slip.dart}` with a 1.2 s pulse that respects `MediaQuery.disableAnimations`
- [ ] T032 [US5] [front] (Blocked by T003 approval) Tests + goldens, then `lib/ui/receipt/state/empty_slip.dart` with the five approved copy variants as named constructors (dashboard, ledger, review, cards, crypto)
- [ ] T033 [US5] [front] (Blocked by T004 approval) Tests + goldens, then `lib/ui/receipt/state/{inline_error_banner.dart,receipt_snackbar.dart,stale_banner.dart}` (snackbar undo action returns a result; stale banner shows relative time and retry)
- [ ] T034 [US5] [front] (Blocked by T001 approval) Tests + goldens, then `lib/ui/receipt/input/jalali_date_time_field.dart` and `showJalaliPicker()` (month paging, leap Esfand, min/max, presets, returns UTC `DateTime` via the T009 formatter)
- [ ] T035 [US5] [front] Add the T031–T034 widgets to the barrel export and the gallery

---

## Phase 7: User Story 4 - Designer reviews everything in one place (Priority: P2)

**Goal**: Gallery + CI golden artifact (FR-041).

**Independent Test**: quickstart §5.

- [ ] T036 [US4] [front] Implement `lib/dev/gallery/` (`/_gallery` route registered only when `bool.fromEnvironment('SF_GALLERY')`), listing every catalog widget grouped as in contracts §1 with all states, plus a currency-mode and text-scale switch; test `test/app/gallery_gate_test.dart` asserts the route is absent without the define
- [ ] T037 [US4] [devops] In the 002 `mobile` CI job, on PRs that change `test/**/goldens/**`, upload a `goldens-diff` artifact (alchemist failure images + changed PNGs) and add a job-summary note asking for designer review (US1 AS3, US4 AS3)

---

## Phase 8: Polish

- [ ] T038 [P] [front] Add `apps/mobile/lib/ui/receipt/README.md`: how to compose screens, the "no raw colors" rule, how to add a widget (mockup → approval → tests/goldens → catalog row), and golden update steps
- [x] T039 [P] [back] Update `specs/RUBRIC-COVERAGE.md` row #8 (Design consistency) with links to the kit, gallery, and golden artifact
- [ ] T040 [front] Run quickstart §1–§6 and record results under "Measured" in `specs/004-receipt-ui-kit/quickstart.md`

---

## Dependencies & Execution Order

```text
Design (T001–T006, parallel, gates T030–T034)
Formatters (T007–T011) → US2 (T012) → US1 (T013–T026) → US3 (T027–T030) → US5 (T031–T035) → US4 (T036–T037) → Polish
```

- T019 needs T012, T018. T023 needs T013, T014, T022. T027–T029 need T013, T014.
- 005–011 `[front]` tasks depend on US1 + US3 (catalog + route map). They can start against placeholders once T029 merges.

### Parallel Opportunities

- All five `[design]` mockups in parallel.
- T013–T018, T020–T022 in parallel (different files) after the harness (T011).

## Parallel Example: User Story 1

```bash
Task: "T013 surfaces"   Task: "T014 buttons"   Task: "T015 toggles/chips"
Task: "T016 text inputs" Task: "T017 keypad/PIN/OTP" Task: "T018 stamps/badges"
```

## Implementation Strategy

1. Kick off the design mockups on day one (they gate only the last widgets).
2. Formatters → text widgets → catalog → shell. Merge the shell early so screen features can branch.
3. State widgets after approvals; gallery last.

## Notes

- Issue export: labels per tag + `feature:004-receipt-ui-kit`, milestone `004 receipt-ui-kit`.
- A golden change always means a designer looks at it.
