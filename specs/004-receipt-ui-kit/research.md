# Research: Receipt UI Kit (004)

## R1. Golden testing

- **Decision**: `alchemist` (Very Good Ventures) for golden tests. CI goldens use a fixed test font setup (bundled Plex fonts loaded in `flutter_test_config.dart`), and platform goldens are skipped, so results are stable across macOS and Linux. Frame is 420×N logical px (matches the mockup PNG width) at device pixel ratio 2. Text scales 1.0 and 1.3.
- **Alternatives**: plain `matchesGoldenFile` (font loading is boilerplate, and macOS vs Linux pixel differences break CI); `golden_toolkit` (archived).

## R2. Jalali calendar

- **Decision**: `shamsi_date` package for Gregorian ↔ Jalali conversion (well-tested, pure Dart). Wrapped in `lib/core/format/jalali.dart` so the package can be swapped. Month and weekday names come from our ARB files, not the package. Tehran offset is a constant `Duration(hours: 3, minutes: 30)` applied to UTC (no tz database needed after Iran's 2022 DST abolition).
- **Vectors**: `testdata/jalali-vectors.json`: ≥ 30 cases including 1403-12-30 (leap), 1404-01-01 Nowruz boundary (UTC 2025-03-20T20:30 → Tehran 2025-03-21 00:00), 23:30 UTC rollover, and the year 1399/1400 boundary.

## R3. Zigzag edge

- **Decision**: `CustomClipper<Path>` with 8 px teeth. Tooth count = `floor(width / 8)`, with the remainder spread evenly (no half teeth). The paper slip uses `ClipPath` plus a shadow painted by a `CustomPainter` on the desk color. Matches the `#zb` pattern in the mockups.

## R4. Charts

- **Decision**: `CustomPainter` for `DonutChart` and `ReceiptProgressBar`, with ink tokens and integer fractions (painter computes angles from `int` sums, converting to `double` only for drawing geometry, never for money values). This keeps INV-7: monetary values stay `int`, and only pixel geometry is `double`.
- **Alternatives**: `fl_chart` (rounded defaults, extra dependency, styling fights the 0 px look).

## R5. Icons

- **Decision**: `material_symbols_icons` (outlined, bundled font, offline). Taxonomy icon names (003) are validated against the package's name map in a unit test.

## R6. Bidi and LTR islands

- **Decision**: An `LtrIsland` helper wraps Latin merchant names, addresses, and codes in `Directionality(ltr)` + `Text` with Unicode isolates (`⁦…⁩`) for inline cases. Addresses and OTP/hash tokens use Plex Mono (DESIGN.md).

## R7. Shell routing

- **Decision**: `StatefulShellRoute.indexedStack` with 4 branches. Sheets and dialogs are `GoRoute`s with a `pageBuilder` returning a modal page (`ModalBottomSheetPage`/`DialogPage` helpers in the kit), so deep links and back work uniformly. Pickers (M01, M08) return values via `context.push<T>()`.

## R8. Gallery gating

- **Decision**: `const bool kGallery = bool.fromEnvironment('SF_GALLERY')`, set by `--dart-define` in debug/staging flavors only. Tree shaking removes the gallery code from release builds (verified by a test that the route list in a release-config build lacks `/_gallery`).

## R9. Debit sign placement

- **Observation**: Mockups show `۲۸۴,۰۰۰-` (minus at the visual left end, i.e. the logical end in RTL) and `۸,۵۰۰,۰۰۰+`. **Decision**: the formatter builds `digits + sign` in logical order inside an RTL context, and golden tests lock the visual result against the mockups.
