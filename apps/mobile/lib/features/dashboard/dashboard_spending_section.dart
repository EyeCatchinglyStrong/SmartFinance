import 'package:flutter/material.dart';

import '../../core/format/digits.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/text/amount_text.dart';
import 'dashboard_provider.dart';
import 'dashboard_state.dart';

/// Monthly spending card matching the approved S02 receipt-style dashboard.
class DashboardSpendingSection extends StatelessWidget {
  const DashboardSpendingSection({
    super.key,
    required this.snapshot,
    this.categoryLabel,
  });

  final DashboardSpendSnapshot snapshot;
  final String Function(String categoryId)? categoryLabel;

  static const _segmentPalette = [
    ReceiptTokens.green,
    ReceiptTokens.teal,
    ReceiptTokens.blue,
    ReceiptTokens.purple,
  ];
  static const _foregroundPalette = [
    ReceiptTokens.greenText,
    ReceiptTokens.tealText,
    ReceiptTokens.blueText,
    ReceiptTokens.purpleText,
  ];

  @override
  Widget build(BuildContext context) {
    final total = snapshot.totalSpendRial ?? 0;
    final buckets = total > 0
        ? topSpendBuckets(snapshot.categories)
        : const <SpendBucket>[];
    final percentages = allocateSpendPercentages(buckets);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border.all(color: ReceiptTokens.ink),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'هزینه‌های این ماه',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: ReceiptTokens.fadedInk,
                fontFamily: ReceiptTokens.fontFamilySans,
              ),
            ),
            const SizedBox(height: 4),
            if (snapshot.status == DashboardSectionStatus.loading)
              const Text(
                'در حال دریافت…',
                style: TextStyle(
                  color: ReceiptTokens.fadedInk,
                  fontFamily: ReceiptTokens.fontFamilySans,
                ),
              )
            else if (snapshot.status == DashboardSectionStatus.ready)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AmountText(
                  minor: total,
                  direction: total < 0
                      ? AmountDirection.debit
                      : AmountDirection.neutral,
                  size: AmountSize.l,
                ),
              ),
            const SizedBox(height: 12),
            if (snapshot.status == DashboardSectionStatus.unavailable)
              _message('هزینه‌های این ماه در دسترس نیست')
            else if (snapshot.status == DashboardSectionStatus.loading)
              const LinearProgressIndicator(minHeight: 4)
            else if (total == 0)
              _zeroSpendMessage()
            else ...[
              _segmentedTape(buckets, percentages),
              const SizedBox(height: 12),
              _legend(buckets, percentages),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segmentedTape(List<SpendBucket> buckets, List<int> percentages) {
    return Semantics(
      label: 'سهم دسته‌بندی‌های هزینه این ماه',
      child: ExcludeSemantics(
        child: Container(
          height: 16,
          decoration: BoxDecoration(
            color: ReceiptTokens.paper,
            border: Border.all(color: ReceiptTokens.ink),
          ),
          clipBehavior: Clip.hardEdge,
          child: Row(
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < buckets.length; index++)
                if (percentages[index] > 0)
                  Expanded(
                    flex: percentages[index],
                    child: ColoredBox(
                      color: _segmentPalette[index % _segmentPalette.length],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(List<SpendBucket> buckets, List<int> percentages) {
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        textDirection: TextDirection.rtl,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var index = 0; index < buckets.length; index++)
            SizedBox(
              width: (constraints.maxWidth - 8) / 2,
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 22,
                    color: _segmentPalette[index % _segmentPalette.length],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _label(buckets[index].categoryId),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        color: ReceiptTokens.ink,
                        fontFamily: ReceiptTokens.fontFamilySans,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${toPersianDigits(percentages[index].toString())}٪',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color:
                          _foregroundPalette[index % _foregroundPalette.length],
                      fontFamily: ReceiptTokens.fontFamilySans,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _zeroSpendMessage() => _message(
    'در این ماه هزینه‌ای ثبت نشده است',
    background: ReceiptTokens.greenTint,
    foreground: ReceiptTokens.greenText,
    border: ReceiptTokens.green,
  );

  Widget _message(
    String message, {
    Color background = ReceiptTokens.paper,
    Color foreground = ReceiptTokens.ink,
    Color border = ReceiptTokens.fadedInk,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    decoration: BoxDecoration(
      color: background,
      border: Border.all(color: border),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: foreground,
        fontFamily: ReceiptTokens.fontFamilySans,
      ),
    ),
  );

  String _label(String id) => id == dashboardRemainderCategoryId
      ? 'سایر مصارف'
      : categoryLabel?.call(id) ?? id;
}
