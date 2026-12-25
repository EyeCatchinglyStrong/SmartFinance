import 'package:flutter/material.dart';

import '../../core/format/digits.dart';
import '../../core/format/money.dart' show CurrencyMode;
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/text/amount_text.dart';
import 'dashboard_provider.dart';
import 'dashboard_state.dart';

/// Monthly spending card matching S02 Receipt v1 and Calm money v2 (Figma Image 4).
class DashboardSpendingSection extends StatelessWidget {
  const DashboardSpendingSection({
    super.key,
    required this.snapshot,
    this.categoryLabel,
    this.jalaliMonth,
    this.onDetailsTap,
    this.currencyMode = CurrencyMode.rial,
    this.dailySpendRials,
  });

  final DashboardSpendSnapshot snapshot;
  final String Function(String categoryId)? categoryLabel;
  final JalaliMonth? jalaliMonth;
  final VoidCallback? onDetailsTap;
  final CurrencyMode currencyMode;
  final List<int>? dailySpendRials;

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
  static const _calmSegmentPalette = [
    CalmTokens.orange,
    CalmTokens.teal,
    CalmTokens.pink,
    CalmTokens.slate,
  ];

  static const _jalaliMonths = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  String _currentMonthName() {
    final m = jalaliMonth?.month ?? 9;
    return _jalaliMonths[(m - 1).clamp(0, 11)];
  }

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final total = snapshot.totalSpendRial ?? 0;
    final buckets = total > 0
        ? topSpendBuckets(snapshot.categories)
        : const <SpendBucket>[];
    final percentages = allocateSpendPercentages(buckets);

    if (isCalm) {
      return _buildCalmSpendingCard(context, total, buckets, percentages);
    }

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
              _segmentedTape(buckets, percentages, isCalm: false),
              const SizedBox(height: 12),
              _legend(buckets, percentages),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCalmSpendingCard(
    BuildContext context,
    int total,
    List<SpendBucket> buckets,
    List<int> percentages,
  ) {
    final monthName = _currentMonthName();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: CalmTokens.card,
        borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'خرج‌های $monthName',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: CalmTokens.ink,
                  ),
                ),
                const Spacer(),
                InkWell(
                  key: const ValueKey('dashboard-spending-details'),
                  borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                  onTap: onDetailsTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'جزئیات',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: CalmTokens.primary,
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_left_rounded,
                              size: 18,
                              color: CalmTokens.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (snapshot.status == DashboardSectionStatus.loading)
                  const Text(
                    'در حال دریافت…',
                    style: TextStyle(color: CalmTokens.muted, fontSize: 14),
                  )
                else if (snapshot.status == DashboardSectionStatus.ready) ...[
                  Flexible(
                    child: AmountText(
                      minor: total,
                      direction: AmountDirection.neutral,
                      showCurrency: false,
                      color: CalmTokens.ink,
                      size: AmountSize.display,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    currencyMode == CurrencyMode.rial ? 'ریال' : 'تومان',
                    style: const TextStyle(
                      fontSize: 13,
                      color: CalmTokens.muted,
                    ),
                  ),
                ] else
                  const Text(
                    'در دسترس نیست',
                    style: TextStyle(color: CalmTokens.muted, fontSize: 12),
                  ),
                const Spacer(),
                SizedBox(
                  width: 92,
                  child:
                      snapshot.status == DashboardSectionStatus.ready &&
                          dailySpendRials != null &&
                          dailySpendRials!.where((value) => value > 0).length >
                              1
                      ? Semantics(
                          label: 'نمودار هزینه‌های ثبت‌شده این ماه',
                          child: ExcludeSemantics(
                            child: SizedBox(
                              height: 30,
                              child: CustomPaint(
                                key: const ValueKey('spending-trend-chart'),
                                painter: _CalmSpendTrendPainter(
                                  dailySpendRials!,
                                ),
                              ),
                            ),
                          ),
                        )
                      : const Text(
                          'نمودار روند در دسترس نیست',
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.2,
                            color: CalmTokens.muted,
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (snapshot.status == DashboardSectionStatus.unavailable)
              const Text(
                'هزینه‌های این ماه در دسترس نیست',
                style: TextStyle(color: CalmTokens.muted, fontSize: 12),
              )
            else if (snapshot.status == DashboardSectionStatus.loading)
              const LinearProgressIndicator(minHeight: 4)
            else if (total == 0)
              const Text(
                'در این ماه هزینه‌ای ثبت نشده است',
                style: TextStyle(color: CalmTokens.muted, fontSize: 12),
              )
            else ...[
              _segmentedTape(buckets, percentages, isCalm: true),
              const SizedBox(height: 18),
              _calmLegend(buckets, percentages),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                const Text(
                  'بودجه',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: CalmTokens.muted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: CalmTokens.segBg,
                      borderRadius: BorderRadius.circular(
                        CalmTokens.radiusPill,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'تنظیم نشده',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _calmLegend(List<SpendBucket> buckets, List<int> percentages) {
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        textDirection: TextDirection.rtl,
        spacing: 16,
        runSpacing: 14,
        children: [
          for (var index = 0; index < buckets.length; index++)
            SizedBox(
              width: (constraints.maxWidth - 16) / 2,
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color:
                          _calmSegmentPalette[index %
                              _calmSegmentPalette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _label(buckets[index].categoryId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CalmTokens.ink2,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${toPersianDigits(percentages[index].toString())}٪',
                    style: const TextStyle(
                      color: CalmTokens.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _segmentedTape(
    List<SpendBucket> buckets,
    List<int> percentages, {
    required bool isCalm,
  }) {
    final palette = isCalm ? _calmSegmentPalette : _segmentPalette;
    if (isCalm) {
      return Semantics(
        label: 'سهم دسته‌بندی‌های هزینه این ماه',
        child: ExcludeSemantics(
          child: SizedBox(
            height: 8,
            child: Row(
              textDirection: TextDirection.rtl,
              children: [
                for (var index = 0; index < buckets.length; index++)
                  if (percentages[index] > 0) ...[
                    if (index > 0) const SizedBox(width: 4),
                    Expanded(
                      flex: percentages[index],
                      child: Container(
                        decoration: BoxDecoration(
                          color: palette[index % palette.length],
                          borderRadius: BorderRadius.circular(
                            CalmTokens.radiusPill,
                          ),
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      );
    }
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
                    child: ColoredBox(color: palette[index % palette.length]),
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
      textDirection: TextDirection.rtl,
      style: TextStyle(
        color: foreground,
        fontFamily: ReceiptTokens.fontFamilySans,
      ),
    ),
  );

  String _label(String categoryId) {
    if (categoryId == dashboardRemainderCategoryId) {
      return 'بقیه';
    }
    return categoryLabel?.call(categoryId) ?? categoryId;
  }
}

class _CalmSpendTrendPainter extends CustomPainter {
  const _CalmSpendTrendPainter(this.values);

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maximum = values.reduce((left, right) => left > right ? left : right);
    if (maximum <= 0) return;
    final paint = Paint()
      ..color = CalmTokens.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const inset = 3.0;
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = inset + (size.width - inset * 2) * index / (values.length - 1);
      final y =
          size.height -
          inset -
          (size.height - inset * 2) * values[index] / maximum;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CalmSpendTrendPainter oldDelegate) =>
      !identical(oldDelegate.values, values);
}
