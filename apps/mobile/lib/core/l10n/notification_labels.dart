/// Pure-Dart notification templates mirrored from `app_fa.arb` and `app_en.arb`.
///
/// Parity with both ARB catalogs and their `@...` placeholder declarations is
/// asserted by `test/core/l10n/notification_labels_test.dart`.
abstract final class NotificationLabels {
  static const Map<String, String> fa = {
    'notif_review_needed_title': 'تراکنش‌های نیازمند بازبینی',
    'notif_review_needed_body':
        '{count} تراکنش جدید دریافت شد که نیازمند تأیید یا تعیین دقیق دسته‌بندی هستند.',
    'notif_income_received_title': 'پیامک واریز حقوق پردازش شد',
    'notif_income_received_body':
        'واریز مبلغ {amount} ثبت شد و موجودی به‌روزرسانی گردید.',
    'notif_template_updated_title': 'به‌روزرسانی قالب پیامک بانک‌ها',
    'notif_template_updated_body':
        'قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه {version})',
  };

  static const Map<String, String> en = {
    'notif_review_needed_title': 'Transactions needing review',
    'notif_review_needed_body':
        '{count} new transactions received that require confirmation or categorization.',
    'notif_income_received_title': 'Salary deposit SMS processed',
    'notif_income_received_body':
        'A deposit of {amount} was recorded and your balance was updated.',
    'notif_template_updated_title': 'Bank SMS templates updated',
    'notif_template_updated_body':
        'Bank SMS templates updated (version {version})',
  };

  /// Localized action button labels aligned with M05 and 011 Sprint 1 routes.
  static const Map<String, String> actionLabelsFa = {
    'review': 'بررسی صف بازبینی',
    'txnDetail': 'مشاهده جزئیات تراکنش',
  };

  static const Map<String, String> actionLabelsEn = {
    'review': 'Review queue',
    'txnDetail': 'View transaction details',
  };

  /// Returns the notification template catalog for [languageCode] (defaults to `fa`).
  static Map<String, String> forLanguageCode(String languageCode) =>
      languageCode.toLowerCase() == 'en' ? en : fa;

  /// Returns the notification action label catalog for [languageCode] (defaults to `fa`).
  static Map<String, String> actionLabelsForLanguageCode(String languageCode) =>
      languageCode.toLowerCase() == 'en' ? actionLabelsEn : actionLabelsFa;
}
