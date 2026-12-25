import 'package:flutter/material.dart';

import '../../core/theme/calm_tokens.dart';
import 'sync_sheet.dart';

class ConsentSheet extends StatelessWidget {
  const ConsentSheet({super.key});
  @override
  Widget build(BuildContext context) => SyncSheet(
    icon: Icons.cloud_outlined,
    title: 'فعال‌سازی همگام‌سازی ابری',
    description: 'اختیاری و قابل خاموش‌کردن',
    confirm: 'تأیید و فعال‌سازی همگام‌سازی',
    cancel: 'انصراف (داده‌ها فقط روی گوشی بمونن)',
    children: [
      for (final (icon, color, title, body) in [
        (
          Icons.lock_outline,
          CalmTokens.green50,
          'رمزگذاری‌شده',
          'نام فروشگاه، یادداشت، عنوان حساب، نام دسته‌های شخصی و الگوها با کلید اختصاصی تو رمز می‌شن.',
        ),
        (
          Icons.visibility_outlined,
          CalmTokens.card,
          'قابل خواندن برای جمع‌بندی ماهانه',
          'مبلغ، تاریخ، شناسه دسته‌بندی و جهت تراکنش برای جمع‌بندی ماهانه در دسترس سرور هستن.',
        ),
        (
          Icons.verified_user_outlined,
          CalmTokens.primary50,
          'متن خام پیامک‌ها هرگز ارسال نمی‌شه',
          'پیامک‌های بانکی فقط روی گوشی تو می‌مونن.',
        ),
      ])
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: color == CalmTokens.green50
                    ? CalmTokens.greenDark
                    : CalmTokens.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: CalmTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      body,
                      style: const TextStyle(
                        height: 1.65,
                        color: CalmTokens.ink2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
