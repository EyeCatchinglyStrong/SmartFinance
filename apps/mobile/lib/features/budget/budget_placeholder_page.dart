import 'package:flutter/material.dart';

import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/data/receipt_stamp.dart';
import '../../ui/receipt/text/leader_row.dart';

class BudgetPlaceholderPage extends StatelessWidget {
  const BudgetPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: ReceiptTokens.purple,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'سقف و اهداف بودجه‌بندی',
                    style: TextStyle(
                      color: ReceiptTokens.ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: ReceiptTokens.softYellow,
                    border: Border.fromBorderSide(
                      BorderSide(color: ReceiptTokens.ink),
                    ),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text('نسخه بعد', style: TextStyle(fontSize: 10)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'مدیریت سقف مخارج ماهانه و هشدارهای هوشمند مصرف',
              style: TextStyle(color: ReceiptTokens.fadedInk, fontSize: 12),
            ),
            const SizedBox(height: 20),
            CustomPaint(
              foregroundPainter: const _DashedBorder(),
              child: Container(
                color: ReceiptTokens.paper,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: ReceiptStamp(
                        text: 'به‌زودی',
                        ink: ReceiptInk.purple,
                        rotation: -6,
                      ),
                    ),
                    const Text(
                      'بودجه‌بندی خودکار در راه است',
                      style: TextStyle(
                        color: ReceiptTokens.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'امکان تعریف سقف مخارج برای هر دسته‌بندی و دریافت اخطار هنگام نزدیک شدن به مرز ۸۰٪ و ۱۰۰٪ بودجه ماهانه.',
                      style: TextStyle(
                        color: ReceiptTokens.fadedInk,
                        fontSize: 12,
                      ),
                    ),
                    const Divider(),
                    LeaderRow(
                      label: const Text('سقف مخارج خوراک و سوپرمارکت:'),
                      value: const Text('۱۵,۰۰۰,۰۰۰ ریال'),
                    ),
                    const SizedBox(height: 8),
                    LeaderRow(
                      label: const Text('هشدار آستانه مصرف:'),
                      value: const Text(
                        '۸۰٪ و ۱۰۰٪',
                        style: TextStyle(color: ReceiptTokens.amber),
                      ),
                    ),
                    const SizedBox(height: 8),
                    LeaderRow(
                      label: const Text('نحوه اطلاع‌رسانی:'),
                      value: const Text('اعلان فوری درون‌برنامه'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: ReceiptTokens.softYellow.withOpacity(.4),
                border: Border.all(color: ReceiptTokens.ink, width: 2),
              ),
              padding: const EdgeInsets.all(12),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'به محض انتشار مطلعم کن',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'اعلان پس از تکمیل قابلیت در آپدیت بعدی',
                          style: TextStyle(
                            color: ReceiptTokens.fadedInk,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.toggle_on, color: ReceiptTokens.purple, size: 36),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: ReceiptTokens.ink.withOpacity(.04),
                border: Border.all(color: ReceiptTokens.fadedInk),
              ),
              padding: const EdgeInsets.all(10),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تضمین حریم خصوصی بودجه',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'تمام محاسبات سقف بودجه به صورت آفلاین بر روی دستگاه شما انجام شده و هیچ آماری به سرور ارسال نمی‌شود.',
                    style: TextStyle(
                      color: ReceiptTokens.fadedInk,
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
  );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ReceiptTokens.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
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
