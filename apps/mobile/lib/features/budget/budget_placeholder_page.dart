import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/data/receipt_stamp.dart';
import '../../ui/receipt/surface/receipt_slip.dart';
import '../../ui/receipt/text/leader_row.dart';

class BudgetPlaceholderPage extends StatelessWidget {
  const BudgetPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) return const _CalmBudgetPlaceholder();
    return Scaffold(
      backgroundColor: isCalm ? CalmTokens.bg : null,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: isCalm ? CalmTokens.card : null,
              padding: ReceiptTokens.slipPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.attach_money,
                        color: isCalm
                            ? CalmTokens.primary
                            : ReceiptTokens.purple,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'سقف و اهداف بودجه‌بندی',
                          style: TextStyle(
                            color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: isCalm
                              ? CalmTokens.primary50
                              : ReceiptTokens.softYellow,
                          borderRadius: BorderRadius.circular(
                            isCalm ? CalmTokens.radiusPill : 0,
                          ),
                          border: isCalm
                              ? null
                              : const Border.fromBorderSide(
                                  BorderSide(color: ReceiptTokens.ink),
                                ),
                        ),
                        child: Padding(
                          padding: isCalm
                              ? const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                )
                              : const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                          child: Text(
                            'نسخه بعد',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isCalm
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isCalm
                                  ? CalmTokens.primary
                                  : ReceiptTokens.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'مدیریت سقف مخارج ماهانه و هشدارهای هوشمند مصرف',
                    style: TextStyle(
                      color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isCalm)
              const Divider(height: 1, thickness: 1, color: CalmTokens.line)
            else
              const _HeaderRule(),
            Expanded(
              child: SingleChildScrollView(
                padding: ReceiptTokens.slipPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isCalm)
                      Container(
                        decoration: BoxDecoration(
                          color: CalmTokens.card,
                          borderRadius: BorderRadius.circular(
                            CalmTokens.radius,
                          ),
                          boxShadow: CalmTokens.cardShadow,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'بودجه‌بندی خودکار در راه است',
                                    style: TextStyle(
                                      color: CalmTokens.ink,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CalmTokens.purple50,
                                    borderRadius: BorderRadius.circular(
                                      CalmTokens.radiusPill,
                                    ),
                                  ),
                                  child: const Text(
                                    'به‌زودی',
                                    style: TextStyle(
                                      color: CalmTokens.purple,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'امکان تعریف سقف مخارج برای هر دسته‌بندی و دریافت اخطار هنگام نزدیک شدن به مرز ۸۰٪ و ۱۰۰٪ بودجه ماهانه.',
                              style: TextStyle(
                                color: CalmTokens.muted,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: CalmTokens.line),
                            const SizedBox(height: 12),
                            const LeaderRow(
                              label: Text('سقف مخارج خوراک و سوپرمارکت:'),
                              value: Text(
                                '۱۵,۰۰۰,۰۰۰ ریال',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              fillLeaderRemainder: true,
                            ),
                            const SizedBox(height: 8),
                            const LeaderRow(
                              label: Text('هشدار آستانه مصرف:'),
                              value: Text(
                                '۸۰٪ و ۱۰۰٪',
                                style: TextStyle(
                                  color: CalmTokens.amberDark,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              fillLeaderRemainder: true,
                            ),
                            const SizedBox(height: 8),
                            const LeaderRow(
                              label: Text('نحوه اطلاع‌رسانی:'),
                              value: Text(
                                'اعلان فوری درون‌برنامه',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              fillLeaderRemainder: true,
                            ),
                          ],
                        ),
                      )
                    else
                      CustomPaint(
                        foregroundPainter: const _DashedBorder(),
                        child: Container(
                          color: ReceiptTokens.paper,
                          child: Stack(
                            children: [
                              const PositionedDirectional(
                                top: 4,
                                end: 4,
                                child: ReceiptStamp(
                                  text: 'به‌زودی',
                                  ink: ReceiptInk.purple,
                                  rotation: -6,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'بودجه‌بندی خودکار در راه است',
                                      style: TextStyle(
                                        color: ReceiptTokens.ink,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 280,
                                        ),
                                        child: Text(
                                          'امکان تعریف سقف مخارج برای هر دسته‌بندی و دریافت اخطار هنگام نزدیک شدن به مرز ۸۰٪ و ۱۰۰٪ بودجه ماهانه.',
                                          style: TextStyle(
                                            color: ReceiptTokens.fadedInk,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const _DottedRule(),
                                    const SizedBox(height: 8),
                                    LeaderRow(
                                      label: const Text(
                                        'سقف مخارج خوراک و سوپرمارکت:',
                                        maxLines: 2,
                                        overflow: TextOverflow.visible,
                                      ),
                                      value: const Text(
                                        '۱۵,۰۰۰,۰۰۰ ریال',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      fillLeaderRemainder: true,
                                    ),
                                    const SizedBox(height: 8),
                                    LeaderRow(
                                      label: const Text('هشدار آستانه مصرف:'),
                                      value: const Text(
                                        '۸۰٪ و ۱۰۰٪',
                                        style: TextStyle(
                                          color: ReceiptTokens.amber,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      fillLeaderRemainder: true,
                                    ),
                                    const SizedBox(height: 8),
                                    LeaderRow(
                                      label: const Text('نحوه اطلاع‌رسانی:'),
                                      value: const Text(
                                        'اعلان فوری درون‌برنامه',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      fillLeaderRemainder: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    SizedBox(height: isCalm ? 16 : 20),
                    Container(
                      decoration: BoxDecoration(
                        color: isCalm
                            ? CalmTokens.primary50
                            : ReceiptTokens.softYellow.withOpacity(.4),
                        borderRadius: BorderRadius.circular(
                          isCalm ? CalmTokens.radius : 0,
                        ),
                        border: isCalm
                            ? null
                            : Border.all(
                                color: ReceiptTokens.ink,
                                width: ReceiptTokens.slipBorderWidth * 2,
                              ),
                      ),
                      padding: EdgeInsets.all(isCalm ? 14 : 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'به محض انتشار مطلعم کن',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isCalm
                                        ? CalmTokens.ink
                                        : ReceiptTokens.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'اعلان پس از تکمیل قابلیت در آپدیت بعدی',
                                  style: TextStyle(
                                    color: isCalm
                                        ? CalmTokens.muted
                                        : ReceiptTokens.fadedInk,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const ExcludeSemantics(child: _TogglePreview()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ReceiptSlip(
                      edge: ReceiptEdge.none,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: isCalm
                                    ? CalmTokens.teal
                                    : ReceiptTokens.teal,
                                size: isCalm ? 16 : 14,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'تضمین حریم خصوصی بودجه',
                                  style: TextStyle(
                                    color: isCalm
                                        ? CalmTokens.ink
                                        : ReceiptTokens.ink,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'تمام محاسبات سقف بودجه به صورت آفلاین بر روی دستگاه شما انجام شده و هیچ آماری به سرور ارسال نمی‌شود.',
                            style: TextStyle(
                              color: isCalm
                                  ? CalmTokens.muted
                                  : ReceiptTokens.fadedInk,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!isCalm) const _BudgetFooter(),
          ],
        ),
      ),
    );
  }
}

class _CalmBudgetPlaceholder extends StatelessWidget {
  const _CalmBudgetPlaceholder();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CalmTokens.bg,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'بازگشت به خانه',
                  onPressed: () => context.goNamed('dashboard'),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'سقف و اهداف بودجه‌بندی',
                    style: TextStyle(
                      color: CalmTokens.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const _BudgetBadge(
                  'به‌زودی',
                  CalmTokens.purple50,
                  CalmTokens.purple,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: CalmTokens.card,
                      borderRadius: BorderRadius.circular(CalmTokens.radius),
                      boxShadow: CalmTokens.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            _BudgetIcon(
                              Icons.auto_awesome_rounded,
                              CalmTokens.purple50,
                              CalmTokens.purple,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _BudgetBadge(
                                    'در نسخه آینده',
                                    CalmTokens.purple50,
                                    CalmTokens.purple,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'بودجه‌بندی خودکار در راه است',
                                    style: TextStyle(
                                      color: CalmTokens.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'امکان تعریف سقف مخارج برای هر دسته‌بندی و دریافت اخطار هنگام نزدیک شدن به مرز ۸۰٪ و ۱۰۰٪ بودجه ماهانه.',
                          style: TextStyle(
                            color: CalmTokens.muted,
                            fontSize: 12,
                            height: 1.7,
                          ),
                        ),
                        const Divider(height: 24, color: CalmTokens.line),
                        const _BudgetPreviewRow(
                          icon: Icons.restaurant_outlined,
                          bg: CalmTokens.orange50,
                          fg: CalmTokens.orange,
                          title: 'سقف مخارج خوراک و سوپرمارکت',
                          subtitle: 'نمونه پیش‌فرض ماهانه',
                          value: '۱٬۵۰۰٬۰۰۰ تومان',
                        ),
                        const _BudgetPreviewRow(
                          icon: Icons.notifications_active_outlined,
                          bg: CalmTokens.amber50,
                          fg: CalmTokens.amberDark,
                          title: 'هشدار آستانه مصرف',
                          subtitle: 'اعلام پیش از عبور از سقف',
                          value: '۸۰٪ و ۱۰۰٪',
                        ),
                        const _BudgetPreviewRow(
                          icon: Icons.notifications_outlined,
                          bg: CalmTokens.primary50,
                          fg: CalmTokens.primary,
                          title: 'نحوه اطلاع‌رسانی',
                          subtitle: 'بدون مزاحمت و کاملاً هوشمند',
                          value: 'اعلان درون‌برنامه',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const ReceiptSlip(
                    edge: ReceiptEdge.none,
                    child: Row(
                      children: [
                        _BudgetIcon(
                          Icons.notifications_outlined,
                          CalmTokens.primary50,
                          CalmTokens.primary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'به محض انتشار مطلعم کن',
                                style: TextStyle(
                                  color: CalmTokens.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'اعلان پس از تکمیل قابلیت در آپدیت بعدی',
                                style: TextStyle(
                                  color: CalmTokens.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ExcludeSemantics(child: _TogglePreview()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: CalmTokens.teal50,
                      borderRadius: BorderRadius.circular(CalmTokens.radius),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BudgetIcon(
                          Icons.shield_outlined,
                          CalmTokens.card,
                          CalmTokens.tealDark,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تضمین حریم خصوصی بودجه',
                                style: TextStyle(
                                  color: CalmTokens.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'تمام محاسبات سقف بودجه به‌صورت آفلاین روی دستگاه تو انجام شده و هیچ آماری به سرور ارسال نمی‌شود.',
                                style: TextStyle(
                                  color: CalmTokens.ink2,
                                  fontSize: 11,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BudgetBadge extends StatelessWidget {
  const _BudgetBadge(this.label, this.bg, this.fg);
  final String label;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _BudgetIcon extends StatelessWidget {
  const _BudgetIcon(this.icon, this.bg, this.fg);
  final IconData icon;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
    child: Icon(icon, color: fg, size: 20),
  );
}

class _BudgetPreviewRow extends StatelessWidget {
  const _BudgetPreviewRow({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.title,
    required this.subtitle,
    required this.value,
  });
  final IconData icon;
  final Color bg;
  final Color fg;
  final String title;
  final String subtitle;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        _BudgetIcon(icon, bg, fg),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: CalmTokens.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: CalmTokens.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TogglePreview extends StatelessWidget {
  const _TogglePreview();

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    if (isCalm) {
      return Container(
        width: 44,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: CalmTokens.primary,
          borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: CalmTokens.card,
            shape: BoxShape.circle,
          ),
        ),
      );
    }
    return SizedBox(
      width: 40,
      height: 20,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ReceiptTokens.purple,
                border: Border.all(color: ReceiptTokens.ink, width: 2),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 14,
              height: 14,
              margin: const EdgeInsetsDirectional.only(start: 2),
              decoration: BoxDecoration(
                color: ReceiptTokens.ink,
                border: Border.all(color: ReceiptTokens.paper),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetFooter extends StatelessWidget {
  const _BudgetFooter();

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _DashedTopRule(),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: const Row(
        children: [
          Expanded(
            child: Text(
              'کد ماژول: SF-BUDGET-V1',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: ReceiptTokens.fadedInk, fontSize: 10),
            ),
          ),
          SizedBox(width: 8),
          SizedBox(
            width: 125,
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '||||| | |||| ||| ||||',
                  maxLines: 1,
                  style: TextStyle(
                    color: ReceiptTokens.ink,
                    fontFamily: ReceiptTokens.fontFamilyMono,
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeaderRule extends StatelessWidget {
  const _HeaderRule();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    thickness: ReceiptTokens.slipBorderWidth * 2,
    color: ReceiptTokens.ink,
  );
}

class _DottedRule extends StatelessWidget {
  const _DottedRule();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    child: CustomPaint(
      painter: const _DottedRulePainter(),
      child: const SizedBox.expand(),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = ReceiptTokens.slipBorderWidth * 2;
    const dash = 6.0;
    for (final y in [0.0, size.height]) {
      for (var x = 0.0; x < size.width; x += dash * 2) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + dash).clamp(0, size.width).toDouble(), y),
          paint,
        );
      }
    }
    for (final x in [0.0, size.width]) {
      for (var y = 0.0; y < size.height; y += dash * 2) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, (y + dash).clamp(0, size.height).toDouble()),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder oldDelegate) => false;
}

class _DashedTopRule extends CustomPainter {
  const _DashedTopRule();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.fadedInk.withOpacity(.4)
      ..strokeWidth = ReceiptTokens.slipBorderWidth;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + 3).clamp(0, size.width).toDouble(), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedTopRule oldDelegate) => false;
}

class _DottedRulePainter extends CustomPainter {
  const _DottedRulePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.ink.withOpacity(.3)
      ..strokeWidth = ReceiptTokens.slipBorderWidth;
    for (var x = 0.0; x < size.width; x += 4) {
      canvas.drawLine(Offset(x, 0), Offset(x + 1, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRulePainter oldDelegate) => false;
}
