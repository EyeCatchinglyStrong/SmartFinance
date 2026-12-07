import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/features/dashboard/notification_renderer.dart';
import 'package:smartfinance/ui/receipt/data/receipt_stamp.dart';

void main() {
  late Map<String, dynamic> faArb;
  late Map<String, dynamic> enArb;

  setUpAll(() {
    faArb = jsonDecode(
      File('lib/core/l10n/app_fa.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    enArb = jsonDecode(
      File('lib/core/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  group('NotificationRenderer', () {
    test('renders review_needed across fa and en with count interpolation, icon, ink, and review action', () {
      final faRendered = NotificationRenderer.render(
        kind: NotificationKind.reviewNeeded,
        params: const ReviewNeededParams(count: 3),
        locale: const Locale('fa'),
        currencyMode: CurrencyMode.rial,
      );
      final enRendered = NotificationRenderer.render(
        kind: NotificationKind.reviewNeeded,
        params: const ReviewNeededParams(count: 3),
        locale: const Locale('en'),
        currencyMode: CurrencyMode.rial,
      );

      expect(faRendered.kind, NotificationKind.reviewNeeded);
      expect(faRendered.title, faArb['notif_review_needed_title']);
      expect(
        faRendered.body,
        (faArb['notif_review_needed_body'] as String).replaceAll('{count}', '۳'),
      );
      expect(faRendered.icon, Icons.fact_check_outlined);
      expect(faRendered.ink, ReceiptInk.teal);
      expect(faRendered.action, const ReviewNotificationAction());
      expect(faRendered.action!.routeName, 'review');

      expect(enRendered.kind, NotificationKind.reviewNeeded);
      expect(enRendered.title, enArb['notif_review_needed_title']);
      expect(
        enRendered.body,
        (enArb['notif_review_needed_body'] as String).replaceAll('{count}', '3'),
      );
      expect(enRendered.icon, Icons.fact_check_outlined);
      expect(enRendered.ink, ReceiptInk.teal);
      expect(enRendered.action, const ReviewNotificationAction());
      expect(enRendered.action!.routeName, 'review');
    });

    test('renders income_received 2840000 Rials in Rial and Toman modes via formatMoney across fa and en', () {
      const amountRial = 2840000;
      final expectedRial = formatMoney(
        amountRial,
        mode: CurrencyMode.rial,
        withUnit: true,
      );
      final expectedToman = formatMoney(
        amountRial,
        mode: CurrencyMode.toman,
        withUnit: true,
      );

      expect(expectedRial, '۲,۸۴۰,۰۰۰ ریال');
      expect(expectedToman, '۲۸۴,۰۰۰ تومان');

      for (final locale in const [Locale('fa'), Locale('en')]) {
        final arb = locale.languageCode == 'en' ? enArb : faArb;
        final rialRendered = NotificationRenderer.render(
          kind: NotificationKind.incomeReceived,
          params: const IncomeReceivedParams(
            amountRial: amountRial,
            transactionId: '  txn-101  ',
          ),
          locale: locale,
          currencyMode: CurrencyMode.rial,
        );
        final tomanRendered = NotificationRenderer.render(
          kind: NotificationKind.incomeReceived,
          params: const IncomeReceivedParams(
            amountRial: amountRial,
            transactionId: 'txn-101',
          ),
          locale: locale,
          currencyMode: CurrencyMode.toman,
        );

        expect(rialRendered.title, arb['notif_income_received_title']);
        expect(
          rialRendered.body,
          (arb['notif_income_received_body'] as String).replaceAll(
            '{amount}',
            expectedRial,
          ),
        );
        expect(rialRendered.body, contains(expectedRial));
        expect(rialRendered.icon, Icons.payments_outlined);
        expect(rialRendered.ink, ReceiptInk.green);
        expect(
          rialRendered.action,
          const TxnDetailNotificationAction(transactionId: 'txn-101'),
        );
        expect(rialRendered.action!.routeName, 'txnDetail');

        expect(tomanRendered.title, arb['notif_income_received_title']);
        expect(
          tomanRendered.body,
          (arb['notif_income_received_body'] as String).replaceAll(
            '{amount}',
            expectedToman,
          ),
        );
        expect(tomanRendered.body, contains(expectedToman));
        expect(tomanRendered.icon, Icons.payments_outlined);
        expect(tomanRendered.ink, ReceiptInk.green);
      }
    });

    test('omits action for income_received when transactionId is missing or blank', () {
      for (final id in <String?>[null, '', '   ']) {
        final rendered = NotificationRenderer.render(
          kind: NotificationKind.incomeReceived,
          params: IncomeReceivedParams(
            amountRial: 2840000,
            transactionId: id,
          ),
          locale: const Locale('fa'),
          currencyMode: CurrencyMode.toman,
        );
        expect(rendered.action, isNull);
      }
    });

    test('renders template_updated across fa and en with version interpolation, icon, ink, and null action', () {
      final faRendered = NotificationRenderer.render(
        kind: NotificationKind.templateUpdated,
        params: const TemplateUpdatedParams(version: '2'),
        locale: const Locale('fa'),
        currencyMode: CurrencyMode.rial,
      );
      final enRendered = NotificationRenderer.render(
        kind: NotificationKind.templateUpdated,
        params: const TemplateUpdatedParams(version: '2'),
        locale: const Locale('en'),
        currencyMode: CurrencyMode.rial,
      );

      expect(faRendered.title, faArb['notif_template_updated_title']);
      expect(
        faRendered.body,
        (faArb['notif_template_updated_body'] as String).replaceAll('{version}', '۲'),
      );
      expect(faRendered.body, 'قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه ۲)');
      expect(faRendered.icon, Icons.system_update_alt_outlined);
      expect(faRendered.ink, ReceiptInk.blue);
      expect(faRendered.action, isNull);

      expect(enRendered.title, enArb['notif_template_updated_title']);
      expect(
        enRendered.body,
        (enArb['notif_template_updated_body'] as String).replaceAll('{version}', '2'),
      );
      expect(enRendered.icon, Icons.system_update_alt_outlined);
      expect(enRendered.ink, ReceiptInk.blue);
      expect(enRendered.action, isNull);

      final semverFa = NotificationRenderer.render(
        kind: NotificationKind.templateUpdated,
        params: const TemplateUpdatedParams(version: '1.4'),
        locale: const Locale('fa'),
        currencyMode: CurrencyMode.toman,
      );
      expect(
        semverFa.body,
        (faArb['notif_template_updated_body'] as String).replaceAll('{version}', '۱.۴'),
      );
    });

    test('throws ArgumentError when kind and params do not match', () {
      expect(
        () => NotificationRenderer.render(
          kind: NotificationKind.reviewNeeded,
          params: const TemplateUpdatedParams(version: '2'),
          locale: const Locale('fa'),
          currencyMode: CurrencyMode.rial,
        ),
        throwsArgumentError,
      );
    });

    test('falls back to Persian catalog for unsupported locales and supports value equality', () {
      final first = NotificationRenderer.render(
        kind: NotificationKind.reviewNeeded,
        params: const ReviewNeededParams(count: 5),
        locale: const Locale('fr'),
        currencyMode: CurrencyMode.rial,
      );
      final second = NotificationRenderer.render(
        kind: NotificationKind.reviewNeeded,
        params: const ReviewNeededParams(count: 5),
        locale: const Locale('fa'),
        currencyMode: CurrencyMode.rial,
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
    });

    test('parses wire notification kinds and handles blank/negative boundary inputs', () {
      expect(NotificationKind.tryParse('review_needed'), NotificationKind.reviewNeeded);
      expect(NotificationKind.tryParse(' INCOME_RECEIVED '), NotificationKind.incomeReceived);
      expect(NotificationKind.tryParse('template_updated'), NotificationKind.templateUpdated);
      expect(NotificationKind.tryParse('budget_threshold'), isNull);

      final clampedReview = NotificationRenderer.render(
        kind: NotificationKind.reviewNeeded,
        params: const ReviewNeededParams(count: -2),
        locale: const Locale('fa'),
        currencyMode: CurrencyMode.rial,
      );
      expect(
        clampedReview.body,
        (faArb['notif_review_needed_body'] as String).replaceAll('{count}', '۰'),
      );

      final blankVersion = NotificationRenderer.render(
        kind: NotificationKind.templateUpdated,
        params: const TemplateUpdatedParams(version: '   '),
        locale: const Locale('en'),
        currencyMode: CurrencyMode.rial,
      );
      expect(
        blankVersion.body,
        (enArb['notif_template_updated_body'] as String).replaceAll('{version}', '—'),
      );
    });

    test('exposes localized action labels without routing side effects', () {
      const reviewAction = ReviewNotificationAction();
      const txnAction = TxnDetailNotificationAction(transactionId: 'txn-9');

      expect(reviewAction.labelForLocale(const Locale('fa')), 'بررسی صف بازبینی');
      expect(reviewAction.labelForLocale(const Locale('en')), 'Review queue');
      expect(txnAction.labelForLocale(const Locale('fa')), 'مشاهده جزئیات تراکنش');
      expect(txnAction.labelForLocale(const Locale('en')), 'View transaction details');
    });
  });
}
