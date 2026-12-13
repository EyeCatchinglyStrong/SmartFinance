import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';

/// Reusable Receipt-styled Pro plan monetization hook modal (`c09_pro_plan_modal`).
class ProUpgradeSheet extends StatelessWidget {
  const ProUpgradeSheet({
    super.key,
    required this.triggerReason,
    this.onInterestRegistered,
  });

  /// Contextual message explaining why the Free tier limit was reached.
  final String triggerReason;

  /// Optional callback invoked when the user taps the Pro trial CTA.
  final VoidCallback? onInterestRegistered;

  static const String defaultCardLimitReason =
      'شما به سقف ۲ کارت نسخه رایگان رسیده‌اید';
  static const String defaultCryptoLimitReason =
      'ردیابی بیش از ۱ کیف پول رمزارز ویژه نسخه حرفه‌ای است';
  static const String defaultExportLimitReason =
      'خروجی اکسل و جستجوی هوشمند ویژه نسخه حرفه‌ای است';

  static const String ctaSnackbarMessage =
      'درگاه پرداخت واقعی در اسپرینت ۴ فعال می‌شود — پلن Pro شما ثبت علاقه‌مندی شد';

  /// Opens [ProUpgradeSheet] as a modal bottom sheet with zero-radius styling.
  static Future<void> show(
    BuildContext context, {
    required String triggerReason,
    VoidCallback? onInterestRegistered,
    bool useRootNavigator = false,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ReceiptTokens.paper.withValues(alpha: 0),
      useRootNavigator: useRootNavigator,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          left: false,
          right: false,
          child: ProUpgradeSheet(
            triggerReason: triggerReason,
            onInterestRegistered: () {
              onInterestRegistered?.call();
              Navigator.of(sheetContext).pop();
              messenger?.hideCurrentSnackBar();
              messenger?.showSnackBar(
                SnackBar(
                  backgroundColor: ReceiptTokens.ink,
                  behavior: SnackBarBehavior.floating,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                    side: BorderSide(color: ReceiptTokens.purple, width: 2),
                  ),
                  content: const Text(
                    ctaSnackbarMessage,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: ReceiptTokens.fontFamilySans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ReceiptTokens.paper,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  static const _proFeatures = [
    (title: 'کارت‌های بانکی نامحدود', tag: 'فعال'),
    (title: 'کیف‌پول‌های رمزارز چندزنجیره‌ای', tag: 'EVM · BTC · TRON'),
    (title: 'هوش مصنوعی ابری (L3/L4) و جستجوی متنی', tag: 'NL Search'),
    (title: 'همگام‌سازی ابری رمزگذاری‌شده', tag: 'AES-256-GCM'),
    (title: 'فضاهای اشتراکی و محاسبه دُنگ', tag: 'Shared Spaces'),
    (title: 'خروجی اکسل و گزارش PDF', tag: 'Export'),
  ];

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 440),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isCalm ? CalmTokens.card : ReceiptTokens.paper,
                    borderRadius: BorderRadius.circular(
                      isCalm ? CalmTokens.radiusDialog : 0,
                    ),
                    border: isCalm
                        ? null
                        : Border.all(color: ReceiptTokens.ink, width: 2),
                    boxShadow: isCalm ? CalmTokens.sheetShadow : null,
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HeaderSection(),
                      const SizedBox(height: 14),
                      _TriggerBanner(reason: triggerReason),
                      const SizedBox(height: 16),
                      const _ComparisonTable(),
                      const SizedBox(height: 16),
                      const _SectionTitle('امکانات کامل نسخه حرفه‌ای (Pro)'),
                      const SizedBox(height: 10),
                      for (final feature in _proFeatures) ...[
                        _FeatureLeaderRow(
                          title: feature.title,
                          tag: feature.tag,
                        ),
                        const SizedBox(height: 6),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: isCalm
                                  ? CalmTokens.line
                                  : ReceiptTokens.ink,
                              width: isCalm ? 1 : 2,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProPrimaryButton(
                              onPressed:
                                  onInterestRegistered ??
                                  () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'اتصال درگاه پرداخت در اسپرینت ۴',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: isCalm
                                    ? CalmTokens.muted
                                    : ReceiptTokens.fadedInk,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                foregroundColor: isCalm
                                    ? CalmTokens.ink2
                                    : ReceiptTokens.ink,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    isCalm ? CalmTokens.radiusSm : 0,
                                  ),
                                ),
                                side: BorderSide(
                                  color: isCalm
                                      ? CalmTokens.line
                                      : ReceiptTokens.ink,
                                  width: isCalm ? 1 : 2,
                                ),
                              ),
                              child: const Text(
                                'ادامه با نسخه رایگان',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isCalm)
                  const SizedBox(
                    height: 8,
                    width: double.infinity,
                    child: CustomPaint(painter: _ZigzagEdgePainter()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
            width: isCalm ? 1 : 2,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ارتقا به نسخه حرفه‌ای (Pro)',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'حسابچی · مدیریت یکپارچه دارایی‌ها',
                  style: TextStyle(
                    fontSize: 12,
                    color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isCalm)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: CalmTokens.purple50,
                borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
              ),
              child: const Text(
                'PRO · ویژه',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CalmTokens.purple,
                ),
              ),
            )
          else
            Transform.rotate(
              angle: -5 * math.pi / 180,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: ReceiptTokens.purpleTint,
                  border: Border.all(color: ReceiptTokens.purple, width: 2),
                ),
                child: const Text(
                  'PRO · ویژه',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.purple,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TriggerBanner extends StatelessWidget {
  const _TriggerBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isCalm ? CalmTokens.primary50 : ReceiptTokens.softYellow,
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
        border: isCalm
            ? null
            : Border.all(color: ReceiptTokens.purple, width: 1.5),
      ),
      child: Text(
        reason,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
          height: 1.5,
        ),
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable();

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
        border: Border.all(
          color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
          width: isCalm ? 1 : 2,
        ),
      ),
      clipBehavior: isCalm ? Clip.antiAlias : Clip.none,
      child: Table(
        border: TableBorder(
          horizontalInside: BorderSide(
            color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
            width: 1,
          ),
          verticalInside: BorderSide(
            color: isCalm ? CalmTokens.line : ReceiptTokens.ink,
            width: 1,
          ),
        ),
        columnWidths: const {
          0: FlexColumnWidth(1.1),
          1: FlexColumnWidth(1.0),
          2: FlexColumnWidth(1.3),
        },
        children: [
          TableRow(
            children: [
              _headerCell(
                'ویژگی',
                isCalm ? CalmTokens.segBg : ReceiptTokens.ink,
                textColor: isCalm ? CalmTokens.ink : ReceiptTokens.paper,
              ),
              _headerCell(
                'رایگان',
                isCalm ? CalmTokens.segBg : ReceiptTokens.ink,
                textColor: isCalm ? CalmTokens.ink : ReceiptTokens.paper,
              ),
              _headerCell(
                'حرفه‌ای (Pro)',
                isCalm ? CalmTokens.primary : ReceiptTokens.purple,
                textColor: CalmTokens.card,
              ),
            ],
          ),
          TableRow(
            children: [
              _bodyCell('هزینه اشتراک'),
              _bodyCell('۰ تومان'),
              Container(
                color: isCalm ? CalmTokens.primary50 : ReceiptTokens.yellow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '۹۹,۰۰۰ تومان/ماه',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isCalm ? CalmTokens.primary : ReceiptTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'یا ۸۹۰,۰۰۰ تومان/سال',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isCalm
                            ? CalmTokens.muted
                            : ReceiptTokens.purpleText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          TableRow(
            children: [
              _bodyCell('کارت‌های بانکی'),
              _bodyCell('حداکثر ۲ کارت'),
              _bodyCell('نامحدود', bold: true),
            ],
          ),
          TableRow(
            children: [
              _bodyCell('کیف پول رمزارز'),
              _bodyCell('حداکثر ۱ کیف پول'),
              _bodyCell('چندزنجیره‌ای نامحدود', bold: true),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _headerCell(
    String text,
    Color bgColor, {
    Color textColor = ReceiptTokens.paper,
  }) {
    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  static Widget _bodyCell(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: ReceiptTokens.ink,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ReceiptTokens.ink, width: 1)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: ReceiptTokens.fadedInk,
        ),
      ),
    );
  }
}

class _FeatureLeaderRow extends StatelessWidget {
  const _FeatureLeaderRow({required this.title, required this.tag});

  final String title;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.ink,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final count = (constraints.maxWidth / 5).floor().clamp(2, 40);
              return Text(
                '·' * count,
                maxLines: 1,
                overflow: TextOverflow.clip,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ReceiptTokens.ink.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w700,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.isCalmV2 ? 8 : 6,
            vertical: context.isCalmV2 ? 3 : 1,
          ),
          decoration: BoxDecoration(
            color: context.isCalmV2
                ? CalmTokens.primary50
                : ReceiptTokens.purpleTint,
            borderRadius: BorderRadius.circular(
              context.isCalmV2 ? CalmTokens.radiusPill : 0,
            ),
            border: context.isCalmV2
                ? null
                : Border.all(color: ReceiptTokens.purple, width: 1),
          ),
          child: Text(
            tag,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: context.isCalmV2
                  ? CalmTokens.primary
                  : ReceiptTokens.purple,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProPrimaryButton extends StatelessWidget {
  const _ProPrimaryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isCalm ? CalmTokens.primary : ReceiptTokens.purple,
          foregroundColor: isCalm ? CalmTokens.card : ReceiptTokens.paper,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radiusPill : 0,
            ),
            side: isCalm
                ? BorderSide.none
                : const BorderSide(color: ReceiptTokens.ink, width: 2),
          ),
        ),
        child: const Text(
          'فعالسازی دوره آزمایشی ۱۴ روزه (به‌زودی)',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ZigzagEdgePainter extends CustomPainter {
  const _ZigzagEdgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.paper
      ..style = PaintingStyle.fill;
    final path = Path()..moveTo(0, 0);
    const toothWidth = 14.0;
    var x = 0.0;
    while (x < size.width) {
      final mid = (x + toothWidth / 2).clamp(0.0, size.width);
      final end = (x + toothWidth).clamp(0.0, size.width);
      path
        ..lineTo(mid, size.height)
        ..lineTo(end, 0);
      x += toothWidth;
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
