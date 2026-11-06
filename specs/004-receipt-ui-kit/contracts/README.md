# Contracts: Receipt UI Kit (004)

Import: `package:smartfinance/ui/receipt/receipt.dart`. Every widget reads tokens through `ReceiptTokens.of(context)`, and none takes a raw `Color` or `double` radius parameter (enum variants only).

## 1. Widget catalog

| Group | Widget | Key params | States (goldens) | Source screens |
|---|---|---|---|---|
| Surface | `ReceiptSlip` | `edge: none\|top\|bottom\|both`, `padding` token, `child` | default, zigzag both | all |
| Surface | `DeskBackground` | `child` | — | all |
| Surface | `SectionHeader` | `title`, `trailing?`, `count?` (`[ ۴۲ تراکنش ثبت‌شده ]`) | default, with trailing | S02–S08 |
| Surface | `ReceiptDivider` | `style: dashed\|dotted\|total\|seal` | each style | all |
| Text | `AmountText` | `minor: int`, `direction: debit\|credit\|neutral`, `size: s\|m\|l\|display`, `showCurrency` | debit, credit, neutral, toman, rial, int64 max | S02–S08, M07, M08 |
| Text | `LeaderRow` | `label`, `value` (widget), `emphasis` | default, emphasized, long label | S05, S07, M07, M10 |
| Text | `JalaliDateText` | `utc: DateTime`, `format: dayHeader\|time\|dateTime\|relative` | today, yesterday, older | S04, S05, M05 |
| Action | `ReceiptButton` | `variant: primary\|secondary\|destructive\|ghost`, `size: m\|bar`, `icon?`, `loading` | default, pressed, disabled, loading (×4 variants) | all |
| Action | `ReceiptIconButton` | `icon`, `semanticLabel`, `badge?` | default, with badge | S02 top bar |
| Action | `SegmentedToggle<T>` | `options`, `value`, `onChanged` | 2 and 3 options | S02, S06, S16, M06 |
| Action | `ReceiptChip` | `label`, `selected`, `kind: filter\|choice` | selected, unselected, disabled | S03, S04, M06 |
| Action | `CheckRow` / `RadioRow` / `SwitchRow` | `label`, `value` | on, off, disabled | M01, M06, M08 |
| Input | `ReceiptTextField` | `label`, `helper?`, `error?`, `prefix?`, `suffix?`, `ltr` | empty, filled, focused, error, disabled | S05, S09, S16, M09 |
| Input | `AmountField` | `controller (int minor)`, `currencyMode` | empty, filled, error | S06, M06, M09 |
| Input | `NumericKeypad` | `variant: amount\|pin`, `onKey` | amount (with `۰۰۰`), pin (with delete) | S06, M04 |
| Input | `PinDots` | `length: 4`, `filled` | 0–4 filled, error shake | M04 |
| Input | `OtpBoxes` | `length: 5`, `onCompleted` | empty, partial, complete, error | S16 |
| Input | `SearchField` | `onChanged` debounce 250 ms | empty, filled | S04, M01 |
| Input | `JalaliDateTimeField` + `showJalaliPicker` | `value`, `min`, `max` | closed, picker open (after c01 approval) | S06, M06 |
| Data | `LedgerRow` | `merchant`, `categoryBadge`, `amountMinor`, `direction`, `subtitle`, `stamp?`, `onTap` | debit, credit, transfer, needs-review, AI stamp, long merchant | S02, S04 |
| Data | `ReviewCard` | `txn summary`, `suggestion`, `confidence`, `actions` | single suggestion, multi-choice (P2P), fee | S03 |
| Data | `ReceiptStamp` | `ink: green\|teal\|amber\|purple\|blue\|red`, `text`, `rotation` (−6…+5°) | each ink | S03, S04, S08, S09, M10 |
| Data | `CategoryBadge` | `categoryId` (taxonomy lookup → label, icon, color token) | each root | S02–S06, M01 |
| Data | `BankCardSlip` | `account` (bank, alias, masked, reported balance, color token, primary) | each color, primary, cash wallet | S07, M08, M09 |
| Data | `ReceiptProgressBar` | `fraction` (int numerator/denominator), `ink` | 0, 45 %, 100 %, over 100 % | S02, S05 |
| Data | `DonutChart` | `segments: [(label, valueMinor, ink)]` | 1, 3, 6 segments | S08 |
| Data | `ConfidenceMeter` | `confidence 0–1`, `threshold 0.8` | 50 %, 65 %, 98 % | S03, S04 |
| Data | `CountBadge` | `count` | 0 (hidden), 3, 99+ | S02 bell |
| Container | `ReceiptSheet` | `title`, `subtitle?`, `body`, `footer?`, `onClose` | short, scrolling, with sticky footer | M01, M03, M05, M06, M08, M09, M10 |
| Container | `ConfirmDialog` | `title`, `body`, `summary rows`, `confirm` (destructive?), `cancel` | default, destructive | M07 |
| Container | `ReceiptTopBar` | `title`, `leading?`, `actions` | title only, with actions | all |
| Container | `ReceiptTapeNav` | `currentIndex`, `onTap` (4 tabs) | each tab active | S02, S04, S08 |
| State* | `SkeletonRow`, `SkeletonSlip` | — | default | S04, S08 |
| State* | `EmptySlip` | `icon`, `title`, `body`, `action?` | with/without action | S02, S03, S04, S07, S08 |
| State* | `InlineErrorBanner` | `message`, `retry?` | default | all lists |
| State* | `ReceiptSnackbar` | `message`, `action?` (e.g. «بازگردانی») | default, with undo | M07 |
| State* | `StaleBanner` | `since`, `onRetry` | default | S08 |

\* Built only after the matching `c0x` mockup is approved (FR-051).

## 2. Formatter API (pure Dart, `lib/core/format/`)

```dart
String formatMoney(int minor, {required CurrencyMode mode, MoneySign sign = MoneySign.auto, bool withUnit = true}); // INV-7: int only
String formatCryptoQuantity(String balanceRaw, int decimals, {int maxFraction = 8});
JalaliDate toJalali(DateTime utc);             // Asia/Tehran +03:30
String formatDayHeader(DateTime utc, DateTime nowUtc);   // «امروز - ۲۴ مهر» / «دیروز - ۲۳ مهر» / «سه‌شنبه ۲۱ مهر»
String formatTime(DateTime utc);               // «۱۰:۱۵»
String toPersianDigits(String s);
```

## 3. Route map (go_router, `lib/app/routes.dart`)

| Route name | Path | Tab | Owner feature |
|---|---|---|---|
| `splash` | `/` | — | 005 (S01) |
| `smsRationale` | `/onboarding/sms-rationale` (sheet) | — | 005 (M03) |
| `auth` | `/auth` | — | 005 (S16) |
| `lock` | `/lock` (overlay) | — | 005 (M04) |
| `dashboard` | `/dashboard` | 0 | 011 (S02) |
| `notifications` | `/dashboard/notifications` (sheet) | 0 | 011 (M05) |
| `review` | `/dashboard/review` | 0 | 007 (S03) |
| `categoryPicker` | `/pick/category` (sheet, returns id) | any | 007 (M01) |
| `ledger` | `/ledger` | 1 | 008 (S04) |
| `ledgerFilter` | `/ledger/filter` (sheet) | 1 | 008 (M06) |
| `txnDetail` | `/ledger/:id` | 1 | 008 (S05) |
| `txnDelete` | `/ledger/:id/delete` (dialog) | 1 | 008 (M07) |
| `accountPicker` | `/pick/account` (sheet, returns id) | any | 008 (M08) |
| `manualEntry` | `/ledger/new` | 1 | 008 (S06) |
| `budget` | `/budget` | 2 | 004 (placeholder) |
| `crypto` | `/crypto` | 3 | 010 (S08) |
| `cryptoAsset` | `/crypto/asset/:symbol` (sheet) | 3 | 010 (M10) |
| `cryptoAdd` | `/crypto/add` | 3 | 010 (S09) |
| `accounts` | `/accounts` | 0 (pushed) | 009 (S07) |
| `accountEdit` | `/accounts/:id/edit` (sheet; `new` for add) | 0 | 009 (M09) |
| `gallery` | `/_gallery` | — | 004 (debug/staging only) |

Route guards (onboarding done, lock state) are added by 005 through a `redirect` hook that 004 leaves as a no-op.
