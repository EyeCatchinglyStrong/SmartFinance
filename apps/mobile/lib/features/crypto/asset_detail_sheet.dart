import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../ledger/domain/money_format.dart';

Future<void> showAssetDetail(
  BuildContext context, {
  required String symbol,
  required String balanceRaw,
  required int decimals,
  required int? priceUsdCents,
  required int? change24hBp,
  required String address,
  required Future<void> Function() removeWallet,
}) {
  final digits = balanceRaw.padLeft(decimals + 1, '0');
  final split = digits.length - decimals;
  final fraction = digits.substring(split).replaceFirst(RegExp(r'0+$'), '');
  final quantity = fraction.isEmpty
      ? digits.substring(0, split)
      : '${digits.substring(0, split)}.$fraction';
  final isCalm = context.isCalmV2;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
    shape: RoundedRectangleBorder(
      borderRadius: isCalm
          ? const BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            )
          : BorderRadius.zero,
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(symbol, style: Theme.of(sheetContext).textTheme.titleLarge),
            ListTile(
              title: const Text('مقدار دقیق'),
              trailing: Text(quantity, textDirection: TextDirection.ltr),
            ),
            if (priceUsdCents != null)
              ListTile(
                title: const Text('قیمت هر واحد'),
                trailing: Text(
                  '${_fixedHundredths(priceUsdCents)} USD',
                  textDirection: TextDirection.ltr,
                ),
              ),
            if (change24hBp != null)
              ListTile(
                title: const Text('تغییر ۲۴ ساعت'),
                trailing: Text('${_fixedHundredths(change24hBp)}٪'),
              ),
            const Divider(),
            const Text('آدرس عمومی کیف پول'),
            SelectableText(address, textDirection: TextDirection.ltr),
            TextButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('کپی آدرس'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: address));
                if (!sheetContext.mounted) return;
                ScaffoldMessenger.of(
                  sheetContext,
                ).showSnackBar(const SnackBar(content: Text('آدرس کپی شد.')));
              },
            ),
            OutlinedButton(
              child: const Text('حذف کیف پول از برنامه'),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: sheetContext,
                  builder: (context) => AlertDialog(
                    title: const Text('حذف کیف پول؟'),
                    content: const Text(
                      'این آدرس و دادهٔ ذخیره‌شدهٔ آن از برنامه حذف می‌شود.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('انصراف'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('حذف'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !sheetContext.mounted) return;
                try {
                  await removeWallet();
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                } catch (_) {
                  if (sheetContext.mounted) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(content: Text('حذف انجام نشد.')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

String _fixedHundredths(int value) {
  final absolute = value.abs();
  final sign = value < 0 ? '-' : '';
  return MoneyFormat.toPersianDigits(
    '$sign${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}',
  );
}
