import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('fa'),
    Locale('en'),
  ];

  /// No description provided for @today.
  ///
  /// In fa, this message translates to:
  /// **'امروز'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In fa, this message translates to:
  /// **'دیروز'**
  String get yesterday;

  /// No description provided for @weekdaySaturday.
  ///
  /// In fa, this message translates to:
  /// **'شنبه'**
  String get weekdaySaturday;

  /// No description provided for @weekdaySunday.
  ///
  /// In fa, this message translates to:
  /// **'یکشنبه'**
  String get weekdaySunday;

  /// No description provided for @weekdayMonday.
  ///
  /// In fa, this message translates to:
  /// **'دوشنبه'**
  String get weekdayMonday;

  /// No description provided for @weekdayTuesday.
  ///
  /// In fa, this message translates to:
  /// **'سه‌شنبه'**
  String get weekdayTuesday;

  /// No description provided for @weekdayWednesday.
  ///
  /// In fa, this message translates to:
  /// **'چهارشنبه'**
  String get weekdayWednesday;

  /// No description provided for @weekdayThursday.
  ///
  /// In fa, this message translates to:
  /// **'پنجشنبه'**
  String get weekdayThursday;

  /// No description provided for @weekdayFriday.
  ///
  /// In fa, this message translates to:
  /// **'جمعه'**
  String get weekdayFriday;

  /// No description provided for @rial.
  ///
  /// In fa, this message translates to:
  /// **'ریال'**
  String get rial;

  /// No description provided for @toman.
  ///
  /// In fa, this message translates to:
  /// **'تومان'**
  String get toman;

  /// No description provided for @monthFarvardin.
  ///
  /// In fa, this message translates to:
  /// **'فروردین'**
  String get monthFarvardin;

  /// No description provided for @monthOrdibehesht.
  ///
  /// In fa, this message translates to:
  /// **'اردیبهشت'**
  String get monthOrdibehesht;

  /// No description provided for @monthKhordad.
  ///
  /// In fa, this message translates to:
  /// **'خرداد'**
  String get monthKhordad;

  /// No description provided for @monthTir.
  ///
  /// In fa, this message translates to:
  /// **'تیر'**
  String get monthTir;

  /// No description provided for @monthMordad.
  ///
  /// In fa, this message translates to:
  /// **'مرداد'**
  String get monthMordad;

  /// No description provided for @monthShahrivar.
  ///
  /// In fa, this message translates to:
  /// **'شهریور'**
  String get monthShahrivar;

  /// No description provided for @monthMehr.
  ///
  /// In fa, this message translates to:
  /// **'مهر'**
  String get monthMehr;

  /// No description provided for @monthAban.
  ///
  /// In fa, this message translates to:
  /// **'آبان'**
  String get monthAban;

  /// No description provided for @monthAzar.
  ///
  /// In fa, this message translates to:
  /// **'آذر'**
  String get monthAzar;

  /// No description provided for @monthDey.
  ///
  /// In fa, this message translates to:
  /// **'دی'**
  String get monthDey;

  /// No description provided for @monthBahman.
  ///
  /// In fa, this message translates to:
  /// **'بهمن'**
  String get monthBahman;

  /// No description provided for @monthEsfand.
  ///
  /// In fa, this message translates to:
  /// **'اسفند'**
  String get monthEsfand;

  /// No description provided for @dashboardTitle.
  ///
  /// In fa, this message translates to:
  /// **'داشبورد'**
  String get dashboardTitle;

  /// No description provided for @dashboardBrand.
  ///
  /// In fa, this message translates to:
  /// **'حسابچی'**
  String get dashboardBrand;

  /// No description provided for @dashboardBrandSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت مالی شخصی و امن'**
  String get dashboardBrandSubtitle;

  /// No description provided for @dashboardNetWorth.
  ///
  /// In fa, this message translates to:
  /// **'مجموع دارایی‌های شما'**
  String get dashboardNetWorth;

  /// No description provided for @dashboardBankAccounts.
  ///
  /// In fa, this message translates to:
  /// **'حساب‌های بانکی'**
  String get dashboardBankAccounts;

  /// No description provided for @dashboardCryptoPortfolio.
  ///
  /// In fa, this message translates to:
  /// **'پورتفوی رمزارز'**
  String get dashboardCryptoPortfolio;

  /// No description provided for @dashboardPartialData.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات ناقص'**
  String get dashboardPartialData;

  /// No description provided for @dashboardStaleData.
  ///
  /// In fa, this message translates to:
  /// **'داده قدیمی است'**
  String get dashboardStaleData;

  /// No description provided for @dashboardReviewUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'صف بررسی در دسترس نیست'**
  String get dashboardReviewUnavailable;

  /// No description provided for @dashboardRecentTransactions.
  ///
  /// In fa, this message translates to:
  /// **'تراکنش‌های اخیر'**
  String get dashboardRecentTransactions;

  /// No description provided for @dashboardTransactionsUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'تراکنش‌های اخیر در دسترس نیست'**
  String get dashboardTransactionsUnavailable;

  /// No description provided for @dashboardLedgerUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'دفتر تراکنش‌ها در دسترس نیست'**
  String get dashboardLedgerUnavailable;

  /// No description provided for @dashboardViewAllTransactions.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده همه تراکنش‌ها'**
  String get dashboardViewAllTransactions;

  /// No description provided for @dashboardBankSync.
  ///
  /// In fa, this message translates to:
  /// **'آخرین همگام‌سازی بانکی'**
  String get dashboardBankSync;

  /// No description provided for @dashboardNetWorthComplete.
  ///
  /// In fa, this message translates to:
  /// **'تراز کل مالی'**
  String get dashboardNetWorthComplete;

  /// No description provided for @dashboardPendingMenu.
  ///
  /// In fa, this message translates to:
  /// **'منو؛ به‌زودی'**
  String get dashboardPendingMenu;

  /// No description provided for @dashboardPendingLock.
  ///
  /// In fa, this message translates to:
  /// **'قفل؛ به‌زودی'**
  String get dashboardPendingLock;

  /// No description provided for @dashboardPendingNotifications.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌ها؛ به‌زودی'**
  String get dashboardPendingNotifications;

  /// No description provided for @dashboardViewAllTransactionsCount.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده همه تراکنش‌ها ({count} قلم)'**
  String dashboardViewAllTransactionsCount(String count);

  /// No description provided for @dashboardReviewHeadline.
  ///
  /// In fa, this message translates to:
  /// **'{count} تراکنش مبهم نیازمند بازبینی شماست'**
  String dashboardReviewHeadline(String count);

  /// No description provided for @accountsTitle.
  ///
  /// In fa, this message translates to:
  /// **'حساب‌ها و کارت‌ها'**
  String get accountsTitle;

  /// No description provided for @accountsBack.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به داشبورد'**
  String get accountsBack;

  /// No description provided for @accountsCardCount.
  ///
  /// In fa, this message translates to:
  /// **'{count} کارت'**
  String accountsCardCount(String count);

  /// No description provided for @accountsBankSubtotal.
  ///
  /// In fa, this message translates to:
  /// **'مجموع مانده تخمینی بانک‌ها'**
  String get accountsBankSubtotal;

  /// No description provided for @accountsUnavailableBalance.
  ///
  /// In fa, this message translates to:
  /// **'مانده در دسترس نیست'**
  String get accountsUnavailableBalance;

  /// No description provided for @accountsLoading.
  ///
  /// In fa, this message translates to:
  /// **'در حال خواندن اطلاعات کارت‌ها'**
  String get accountsLoading;

  /// No description provided for @accountsUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات حساب‌ها در دسترس نیست'**
  String get accountsUnavailable;

  /// No description provided for @accountsEmpty.
  ///
  /// In fa, this message translates to:
  /// **'هنوز کارتی ثبت نشده است'**
  String get accountsEmpty;

  /// No description provided for @accountsBankCards.
  ///
  /// In fa, this message translates to:
  /// **'کارت‌های بانکی شناسایی‌شده'**
  String get accountsBankCards;

  /// No description provided for @accountsAddCard.
  ///
  /// In fa, this message translates to:
  /// **'افزودن کارت بانکی جدید'**
  String get accountsAddCard;

  /// No description provided for @accountsCardNumber.
  ///
  /// In fa, this message translates to:
  /// **'شماره کارت'**
  String get accountsCardNumber;

  /// No description provided for @accountsReportedBalance.
  ///
  /// In fa, this message translates to:
  /// **'آخرین مانده اعلامی'**
  String get accountsReportedBalance;

  /// No description provided for @accountsEstimatedBalance.
  ///
  /// In fa, this message translates to:
  /// **'مانده تخمینی'**
  String get accountsEstimatedBalance;

  /// No description provided for @accountsPrimary.
  ///
  /// In fa, this message translates to:
  /// **'حساب اصلی'**
  String get accountsPrimary;

  /// No description provided for @accountsLastMessage.
  ///
  /// In fa, this message translates to:
  /// **'آخرین پیامک: {day}، {time}'**
  String accountsLastMessage(String day, String time);

  /// No description provided for @accountsLastFourSemantics.
  ///
  /// In fa, this message translates to:
  /// **'چهار رقم پایانی کارت: {lastFour}'**
  String accountsLastFourSemantics(String lastFour);

  /// No description provided for @notif_review_needed_title.
  ///
  /// In fa, this message translates to:
  /// **'تراکنش‌های نیازمند بازبینی'**
  String get notif_review_needed_title;

  /// No description provided for @notif_review_needed_body.
  ///
  /// In fa, this message translates to:
  /// **'{count} تراکنش جدید دریافت شد که نیازمند تأیید یا تعیین دقیق دسته‌بندی هستند.'**
  String notif_review_needed_body(String count);

  /// No description provided for @notif_income_received_title.
  ///
  /// In fa, this message translates to:
  /// **'پیامک واریز حقوق پردازش شد'**
  String get notif_income_received_title;

  /// No description provided for @notif_income_received_body.
  ///
  /// In fa, this message translates to:
  /// **'واریز مبلغ {amount} ثبت شد و موجودی به‌روزرسانی گردید.'**
  String notif_income_received_body(String amount);

  /// No description provided for @notif_template_updated_title.
  ///
  /// In fa, this message translates to:
  /// **'به‌روزرسانی قالب پیامک بانک‌ها'**
  String get notif_template_updated_title;

  /// No description provided for @notif_template_updated_body.
  ///
  /// In fa, this message translates to:
  /// **'قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه {version})'**
  String notif_template_updated_body(String version);

  /// No description provided for @navTabPosition.
  ///
  /// In fa, this message translates to:
  /// **'تب {index} از {total}'**
  String navTabPosition(String index, String total);

  /// No description provided for @navVoiceEntry.
  ///
  /// In fa, this message translates to:
  /// **'ثبت صوتی'**
  String get navVoiceEntry;

  /// No description provided for @hiddenBalance.
  ///
  /// In fa, this message translates to:
  /// **'مبلغ پنهان'**
  String get hiddenBalance;

  /// No description provided for @dashboardHideBalances.
  ///
  /// In fa, this message translates to:
  /// **'پنهان کردن موجودی'**
  String get dashboardHideBalances;

  /// No description provided for @dashboardShowBalances.
  ///
  /// In fa, this message translates to:
  /// **'نمایش موجودی'**
  String get dashboardShowBalances;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
