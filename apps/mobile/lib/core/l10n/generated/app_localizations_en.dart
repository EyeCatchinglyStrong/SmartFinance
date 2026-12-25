// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get weekdaySaturday => 'Saturday';

  @override
  String get weekdaySunday => 'Sunday';

  @override
  String get weekdayMonday => 'Monday';

  @override
  String get weekdayTuesday => 'Tuesday';

  @override
  String get weekdayWednesday => 'Wednesday';

  @override
  String get weekdayThursday => 'Thursday';

  @override
  String get weekdayFriday => 'Friday';

  @override
  String get rial => 'Rial';

  @override
  String get toman => 'Toman';

  @override
  String get monthFarvardin => 'Farvardin';

  @override
  String get monthOrdibehesht => 'Ordibehesht';

  @override
  String get monthKhordad => 'Khordad';

  @override
  String get monthTir => 'Tir';

  @override
  String get monthMordad => 'Mordad';

  @override
  String get monthShahrivar => 'Shahrivar';

  @override
  String get monthMehr => 'Mehr';

  @override
  String get monthAban => 'Aban';

  @override
  String get monthAzar => 'Azar';

  @override
  String get monthDey => 'Dey';

  @override
  String get monthBahman => 'Bahman';

  @override
  String get monthEsfand => 'Esfand';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get dashboardBrand => 'SmartFinance';

  @override
  String get dashboardBrandSubtitle => 'Personal finance, kept secure';

  @override
  String get dashboardNetWorth => 'Your total assets';

  @override
  String get dashboardBankAccounts => 'Bank accounts';

  @override
  String get dashboardCryptoPortfolio => 'Crypto portfolio';

  @override
  String get dashboardPartialData => 'Partial data';

  @override
  String get dashboardStaleData => 'Data may be out of date';

  @override
  String get dashboardReviewUnavailable => 'Review queue unavailable';

  @override
  String get dashboardRecentTransactions => 'Recent transactions';

  @override
  String get dashboardTransactionsUnavailable =>
      'Recent transactions unavailable';

  @override
  String get dashboardLedgerUnavailable => 'Ledger unavailable';

  @override
  String get dashboardViewAllTransactions => 'View all transactions';

  @override
  String get dashboardBankSync => 'Last bank sync';

  @override
  String get dashboardNetWorthComplete => 'Total financial balance';

  @override
  String get dashboardPendingMenu => 'Menu; coming soon';

  @override
  String get dashboardPendingLock => 'Lock; coming soon';

  @override
  String get dashboardPendingNotifications => 'Notifications; coming soon';

  @override
  String dashboardViewAllTransactionsCount(String count) {
    return 'View all transactions ($count items)';
  }

  @override
  String dashboardReviewHeadline(String count) {
    return '$count unclear transactions need review';
  }

  @override
  String get accountsTitle => 'Accounts and cards';

  @override
  String get accountsBack => 'Back to dashboard';

  @override
  String accountsCardCount(String count) {
    return '$count cards';
  }

  @override
  String get accountsBankSubtotal => 'Estimated bank balance total';

  @override
  String get accountsUnavailableBalance => 'Balance unavailable';

  @override
  String get accountsLoading => 'Reading card details';

  @override
  String get accountsUnavailable => 'Account details unavailable';

  @override
  String get accountsEmpty => 'No cards added yet';

  @override
  String get accountsBankCards => 'Bank cards';

  @override
  String get accountsAddCard => 'Add a bank card';

  @override
  String get accountsCardNumber => 'Card number';

  @override
  String get accountsReportedBalance => 'Last reported balance';

  @override
  String get accountsEstimatedBalance => 'Estimated balance';

  @override
  String get accountsPrimary => 'Primary account';

  @override
  String accountsLastMessage(String day, String time) {
    return 'Last message: $day, $time';
  }

  @override
  String accountsLastFourSemantics(String lastFour) {
    return 'Card ending in $lastFour';
  }

  @override
  String get notif_review_needed_title => 'Transactions needing review';

  @override
  String notif_review_needed_body(String count) {
    return '$count new transactions received that require confirmation or categorization.';
  }

  @override
  String get notif_income_received_title => 'Salary deposit SMS processed';

  @override
  String notif_income_received_body(String amount) {
    return 'A deposit of $amount was recorded and your balance was updated.';
  }

  @override
  String get notif_template_updated_title => 'Bank SMS templates updated';

  @override
  String notif_template_updated_body(String version) {
    return 'Bank SMS templates updated (version $version)';
  }

  @override
  String navTabPosition(String index, String total) {
    return 'tab $index of $total';
  }

  @override
  String get navVoiceEntry => 'Voice entry';

  @override
  String get hiddenBalance => 'Hidden balance';

  @override
  String get dashboardHideBalances => 'Hide balances';

  @override
  String get dashboardShowBalances => 'Show balances';
}
