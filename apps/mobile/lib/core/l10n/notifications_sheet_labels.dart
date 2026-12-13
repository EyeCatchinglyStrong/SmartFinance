import 'package:flutter/widgets.dart';

import '../format/digits.dart';

/// Localized M05 chrome strings; notification copy itself comes from ARB.
abstract final class NotificationsSheetLabels {
  static String title(Locale locale) => _english(locale)
      ? 'Notifications and financial alerts'
      : 'اعلان‌ها و هشدارهای مالی';

  static String unread(int count, Locale locale) {
    if (_english(locale)) {
      return count == 0 ? 'No unread messages' : '$count new messages';
    }
    return count == 0
        ? 'پیام خوانده‌نشده‌ای وجود ندارد'
        : '${toPersianDigits('$count')} پیام جدید ثبت شده است';
  }

  static String empty(Locale locale) =>
      _english(locale) ? 'There are no notifications' : 'اعلانی وجود ندارد';

  static String unavailable(Locale locale) => _english(locale)
      ? 'Notifications are unavailable'
      : 'اعلان‌ها در دسترس نیستند';

  static String clearAll(Locale locale) =>
      _english(locale) ? 'Clear all' : 'پاک کردن همه';

  static String close(Locale locale) => _english(locale) ? 'Close' : 'بستن';

  static String returnToDashboard(Locale locale) => _english(locale)
      ? 'Close and return to dashboard'
      : 'بستن و بازگشت به داشبورد';

  static bool _english(Locale locale) => locale.languageCode == 'en';
}
