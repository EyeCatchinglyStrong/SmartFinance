import 'package:flutter/material.dart';

import '../../core/theme/receipt_tokens.dart';

/// M03 SMS Permission Rationale modal sheet (Receipt Design System, 005/T027).
/// Explains INV-1/INV-2 on-device SMS parsing before requesting OS permissions.
class SmsRationaleSheet extends StatelessWidget {
  const SmsRationaleSheet({
    super.key,
    required this.onGrantPermissions,
    required this.onContinueManual,
  });

  final VoidCallback onGrantPermissions;
  final VoidCallback onContinueManual;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ReceiptTokens.paper,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ReceiptTokens.greenTint,
              border: Border.all(color: ReceiptTokens.green, width: 1.5),
            ),
            child: const Text(
              'پردازش ۱۰۰٪ آفلاین روی گوشی',
              style: TextStyle(
                color: ReceiptTokens.greenText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'چرا به دسترسی پیامک نیاز داریم؟',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'اسمارت‌فایننس تنها پیامک‌های بانکی را روی همین گوشی می‌خواند تا هزینه‌ها خودکار ثبت شوند. متن خام پیامک، شماره کارت و شماره حساب هرگز به سرور ارسال نمی‌شود.',
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: ReceiptTokens.fadedInk,
            ),
          ),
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
            style: OutlinedButton.styleFrom(
              foregroundColor: ReceiptTokens.ink,
              side: const BorderSide(color: ReceiptTokens.ink, width: 1.5),
              shape: const RoundedRectangleBorder(),
            ),
            child: const Text('ثبت دستی (بدون دسترسی پیامک)'),
          ),
        ],
      ),
    );
  }
}
