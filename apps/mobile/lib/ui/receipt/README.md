# Receipt UI Kit (`004`)

Shared Persian RTL **Ink Receipt System** UI kit for SmartFinance (`apps/mobile`).
Import only the public barrel:

```dart
import 'package:smartfinance/ui/receipt/receipt.dart';
```

Gallery-only fixtures under `lib/dev/gallery/` are intentionally excluded from `receipt.dart` and compiled only when `--dart-define=SF_GALLERY=true` is set.

---

## Non-Negotiable Token & Boundary Rules

- **No raw colors, radii, or font families outside `lib/core/theme/`**:
  - Never write `Color(0x...)`, `Colors.*`, nonzero `BorderRadius.circular(...)`, or `fontFamily: '...'` inside `lib/ui/receipt/`, `lib/features/`, or `lib/dev/`.
  - Read all colors, ink pairs, typography, spacing, and 0 px geometry exclusively from `ReceiptTokens` (`package:smartfinance/core/theme/receipt_tokens.dart`) and `ReceiptTheme` (`package:smartfinance/core/theme/receipt_theme.dart`).
- **Integer-only money (`INV-7`)**: Monetary amounts passed into `AmountText`, `AmountField`, `LedgerRow`, `ReviewCard`, `BankCardSlip`, `ReceiptProgressBar`, and `DonutChart` use `int` minor units (Rials) or `int` fractions—never floats.
- **Catalog completeness note (`004/T018`)**: `CategoryBadge`, `CountBadge`, and `ConfidenceMeter` are owned by `004/T018` (pending merge). Until `004/T018` lands, feature callers and `/_gallery` supply synthetic badge widgets for `LedgerRow.categoryBadge`, `ReviewCard.suggestedCategory`, `ReviewCard.confidence`, and `ReceiptIconButton.badge`.

---

## Approval-to-Golden Workflow

Every screen, modal, and state (`c01`–`c05` and beyond) follows this gate before shipping:

1. **Mockup & Human Approval**: Author the standalone RTL HTML + PNG mockup under `docs/design-system/screens/` and obtain human designer sign-off recorded as `APPROVED` in [`SCREEN_CATALOG.md`](../../../../docs/design-system/SCREEN_CATALOG.md).
2. **Contract Check**: Verify widget signatures, group placement, and route bindings against [`contracts/README.md`](../../../../specs/004-receipt-ui-kit/contracts/README.md).
3. **TDD + Widget Tests**: Write behavioral, accessibility (`Semantics`, 48 dp touch targets, reduced motion), and `int64`/Jalali boundary tests before implementation.
4. **Alchemist Goldens (`1.0×` & `1.3×`)**: Capture CI goldens at `420×N` logical px (DPR `2.0`) across `1.0` and `1.3` text scales using `receiptGoldenTest` (`test/helpers/golden.dart`) and review pixel output against the approved HTML/PNG mockup.
5. **Gallery Verification**: Launch the isolated component gallery with `--dart-define=SF_GALLERY=true` to verify Rial/Toman switching and `1.0×` / `1.3×` text scaling in isolation.

---

## Composition Example

```dart
import 'package:flutter/material.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

class SampleReceiptSlipCard extends StatelessWidget {
  const SampleReceiptSlipCard({
    super.key,
    required this.occurredAtUtc,
    required this.onConfirm,
  });

  final DateTime occurredAtUtc;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => DeskBackground(
    child: Padding(
      padding: ReceiptTokens.slipPadding,
      child: ReceiptSlip(
        edge: ReceiptEdge.both,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(
              title: 'جزئیات تراکنش',
              trailing: ReceiptStamp(
                text: 'تأیید‌شده',
                ink: ReceiptInk.green,
                rotation: -3,
              ),
            ),
            const SizedBox(height: ReceiptTokens.containerSectionGap),
            const ReceiptDivider(style: ReceiptDividerStyle.dashed),
            const SizedBox(height: ReceiptTokens.containerGap),
            const LeaderRow(
              label: Text('کافه نادری'),
              emphasis: true,
              value: AmountText(
                minor: -284000,
                direction: AmountDirection.debit,
              ),
            ),
            const SizedBox(height: ReceiptTokens.containerGap),
            LeaderRow(
              label: const Text('زمان ثبت'),
              value: JalaliDateText(
                utc: occurredAtUtc,
                format: JalaliDateFormat.dateTime,
              ),
            ),
            const SizedBox(height: ReceiptTokens.containerSectionGap),
            ReceiptButton(
              label: 'ثبت نهایی',
              icon: Icons.check,
              onPressed: onConfirm,
            ),
          ],
        ),
      ),
    ),
  );
}
```

---

## Verification & Tooling Commands

### Design Token Guard
Run from repository root:
```bash
bash scripts/check-design-tokens.sh
```

### Golden Capture & Review
Run from `apps/mobile`:
```bash
# Capture / update CI goldens (1.0x and 1.3x scales)
flutter test --tags golden --update-goldens

# Verify CI goldens without modifying PNGs
flutter test --tags golden
```

### Component Gallery (`/_gallery`)
Run from `apps/mobile`:
```bash
# Launch app with /_gallery enabled (debug/staging only)
flutter run --dart-define=SF_GALLERY=true

# Verify gallery gate both disabled and enabled
flutter test test/app/gallery_gate_test.dart
flutter test --dart-define=SF_GALLERY=true test/app/gallery_gate_test.dart
```

---

## References

- [Receipt UI Kit Contracts (`contracts/README.md`)](../../../../specs/004-receipt-ui-kit/contracts/README.md)
- [Receipt UI Kit Quickstart (`quickstart.md`)](../../../../specs/004-receipt-ui-kit/quickstart.md)
- [Design Mockup & Approval Workflow (`design-mockup-workflow.md`)](../../../../docs/guidelines/design-mockup-workflow.md)
- [Screen Approval Register (`SCREEN_CATALOG.md`)](../../../../docs/design-system/SCREEN_CATALOG.md)
