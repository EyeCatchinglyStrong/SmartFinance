// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get today => 'امروز';

  @override
  String get yesterday => 'دیروز';

  @override
  String get weekdaySaturday => 'شنبه';

  @override
  String get weekdaySunday => 'یکشنبه';

  @override
  String get weekdayMonday => 'دوشنبه';

  @override
  String get weekdayTuesday => 'سه‌شنبه';

  @override
  String get weekdayWednesday => 'چهارشنبه';

  @override
  String get weekdayThursday => 'پنجشنبه';

  @override
  String get weekdayFriday => 'جمعه';

  @override
  String get rial => 'ریال';

  @override
  String get toman => 'تومان';

  @override
  String get monthFarvardin => 'فروردین';

  @override
  String get monthOrdibehesht => 'اردیبهشت';

  @override
  String get monthKhordad => 'خرداد';

  @override
  String get monthTir => 'تیر';

  @override
  String get monthMordad => 'مرداد';

  @override
  String get monthShahrivar => 'شهریور';

  @override
  String get monthMehr => 'مهر';

  @override
  String get monthAban => 'آبان';

  @override
  String get monthAzar => 'آذر';

  @override
  String get monthDey => 'دی';

  @override
  String get monthBahman => 'بهمن';

  @override
  String get monthEsfand => 'اسفند';

  @override
  String get dashboardTitle => 'داشبورد';

  @override
  String get dashboardBrand => 'حسابچی';

  @override
  String get dashboardBrandSubtitle => 'مدیریت مالی شخصی و امن';

  @override
  String get dashboardNetWorth => 'مجموع دارایی‌های شما';

  @override
  String get dashboardBankAccounts => 'حساب‌های بانکی';

  @override
  String get dashboardCryptoPortfolio => 'پورتفوی رمزارز';

  @override
  String get dashboardPartialData => 'اطلاعات ناقص';

  @override
  String get dashboardStaleData => 'داده قدیمی است';

  @override
  String get dashboardReviewUnavailable => 'صف بررسی در دسترس نیست';

  @override
  String get dashboardRecentTransactions => 'تراکنش‌های اخیر';

  @override
  String get dashboardTransactionsUnavailable =>
      'تراکنش‌های اخیر در دسترس نیست';

  @override
  String get dashboardLedgerUnavailable => 'دفتر تراکنش‌ها در دسترس نیست';

  @override
  String get dashboardViewAllTransactions => 'مشاهده همه تراکنش‌ها';

  @override
  String get dashboardBankSync => 'آخرین همگام‌سازی بانکی';

  @override
  String get dashboardNetWorthComplete => 'تراز کل مالی';

  @override
  String get dashboardPendingMenu => 'منو؛ به‌زودی';

  @override
  String get dashboardPendingLock => 'قفل؛ به‌زودی';

  @override
  String get dashboardPendingNotifications => 'اعلان‌ها؛ به‌زودی';

  @override
  String dashboardViewAllTransactionsCount(String count) {
    return 'مشاهده همه تراکنش‌ها ($count قلم)';
  }

  @override
  String dashboardReviewHeadline(String count) {
    return '$count تراکنش مبهم نیازمند بازبینی شماست';
  }

  @override
  String get accountsTitle => 'حساب‌ها و کارت‌ها';

  @override
  String get accountsBack => 'بازگشت به داشبورد';

  @override
  String accountsCardCount(String count) {
    return '$count کارت';
  }

  @override
  String get accountsBankSubtotal => 'مجموع مانده تخمینی بانک‌ها';

  @override
  String get accountsUnavailableBalance => 'مانده در دسترس نیست';

  @override
  String get accountsLoading => 'در حال خواندن اطلاعات کارت‌ها';

  @override
  String get accountsUnavailable => 'اطلاعات حساب‌ها در دسترس نیست';

  @override
  String get accountsEmpty => 'هنوز کارتی ثبت نشده است';

  @override
  String get accountsBankCards => 'کارت‌های بانکی شناسایی‌شده';

  @override
  String get accountsAddCard => 'افزودن کارت بانکی جدید';

  @override
  String get accountsCardNumber => 'شماره کارت';

  @override
  String get accountsReportedBalance => 'آخرین مانده اعلامی';

  @override
  String get accountsEstimatedBalance => 'مانده تخمینی';

  @override
  String get accountsPrimary => 'حساب اصلی';

  @override
  String accountsLastMessage(String day, String time) {
    return 'آخرین پیامک: $day، $time';
  }

  @override
  String accountsLastFourSemantics(String lastFour) {
    return 'چهار رقم پایانی کارت: $lastFour';
  }

  @override
  String get notif_review_needed_title => 'تراکنش‌های نیازمند بازبینی';

  @override
  String notif_review_needed_body(String count) {
    return '$count تراکنش جدید دریافت شد که نیازمند تأیید یا تعیین دقیق دسته‌بندی هستند.';
  }

  @override
  String get notif_income_received_title => 'پیامک واریز حقوق پردازش شد';

  @override
  String notif_income_received_body(String amount) {
    return 'واریز مبلغ $amount ثبت شد و موجودی به‌روزرسانی گردید.';
  }

  @override
  String get notif_template_updated_title => 'به‌روزرسانی قالب پیامک بانک‌ها';

  @override
  String notif_template_updated_body(String version) {
    return 'قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه $version)';
  }

  @override
  String navTabPosition(String index, String total) {
    return 'تب $index از $total';
  }

  @override
  String get navVoiceEntry => 'ثبت صوتی';

  @override
  String get hiddenBalance => 'مبلغ پنهان';

  @override
  String get dashboardHideBalances => 'پنهان کردن موجودی';

  @override
  String get dashboardShowBalances => 'نمایش موجودی';
}
