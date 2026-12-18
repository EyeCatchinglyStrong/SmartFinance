import 'package:flutter/material.dart';

import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';

/// M03 SMS Permission Rationale modal sheet (Receipt Design System, 005/T027).
/// Explains INV-1/INV-2 on-device SMS parsing before requesting OS permissions.
class SmsRationaleSheet extends StatelessWidget {
  const SmsRationaleSheet({
    super.key,
    required this.onGrantPermissions,
    required this.onContinueManual,
    this.informationalOnly = false,
  });

  final VoidCallback onGrantPermissions;
  final VoidCallback onContinueManual;
  final bool informationalOnly;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    return Container(
      color: calm ? CalmTokens.card : ReceiptTokens.paper,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: calm ? CalmTokens.green50 : ReceiptTokens.greenTint,
              borderRadius: calm
                  ? BorderRadius.circular(CalmTokens.radiusPill)
                  : BorderRadius.zero,
              border: calm
                  ? null
                  : Border.all(color: ReceiptTokens.green, width: 1.5),
            ),
            child: Text(
              'پردازش ۱۰۰٪ آفلاین روی گوشی',
              style: TextStyle(
                color: calm ? CalmTokens.greenDark : ReceiptTokens.greenText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'چرا به دسترسی پیامک نیاز داریم؟',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: calm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'حسابچی تنها پیامک‌های بانکی را روی همین گوشی می‌خواند تا هزینه‌ها خودکار ثبت شوند. متن خام پیامک، شماره کارت و شماره حساب هرگز به سرور ارسال نمی‌شود.',
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: calm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
          if (calm) ...[
            const SizedBox(height: 16),
            const Text(
              'دریافت خودکار پیامک به فرستنده‌های بانکی شناخته‌شده محدود است. مبلغ، زمان و نوع تراکنش برای ثبت هزینه استخراج می‌شود.',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: CalmTokens.muted,
              ),
            ),
          ],
          if (!informationalOnly) ...[
            const SizedBox(height: 20),
            ElevatedButton(
              key: const Key('m03_grant_button'),
              onPressed: onGrantPermissions,
              child: const Text('تأیید و اعطای دسترسی'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('m03_manual_button'),
              onPressed: onContinueManual,
              style: calm
                  ? null
                  : OutlinedButton.styleFrom(
                      foregroundColor: ReceiptTokens.ink,
                      side: const BorderSide(
                        color: ReceiptTokens.ink,
                        width: 1.5,
                      ),
                      shape: const RoundedRectangleBorder(),
                    ),
              child: const Text('ثبت دستی (بدون دسترسی پیامک)'),
            ),
          ],
        ],
      ),
    );
  }
}
