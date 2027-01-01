import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/data/local/repositories/ingestion_repository.dart';
import 'package:smartfinance/data/local/repositories/rule_repository.dart';
import 'package:smartfinance/ingestion/classify/template_hint_classifier.dart';
import 'package:smartfinance/ingestion/classify/transaction_classifier.dart';
import 'package:smartfinance/ingestion/ledger/account_discovery.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/ingestion/parse/fallback_parser.dart';
import 'package:smartfinance/ingestion/parse/pattern_lint.dart';
import 'package:smartfinance/ingestion/parse/template_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late IngestionRepository repo;
  const now = 1700000000000;
  Future<String?> ingest(String id, String body, [int time = now]) =>
      repo.ingest(id: id, sender: 'BankMellat', body: body, receivedAt: time);
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = await openBundledIngestion(Future.value(db));
  });

  test('006/T021 accepts named fields and rejects unsupported patterns', () {
    expect(
      compileTemplatePattern(r'(?P<amount>[0-9]+)')
          .firstMatch('25')!
          .namedGroup('amount'),
      '25',
    );
    for (final p in [r'(a+)+', r'(?=abc)', r'(abc)\1']) {
      expect(() => compileTemplatePattern(p), throwsFormatException);
    }
  });
  test('006/T021 priority, Persian digits and Toman conversion use the same template', () async {
    final catalog = jsonDecode(
      await rootBundle.loadString('assets/catalog/bundle.v1.json'),
    );
    final template = (catalog['templates'] as List).singleWhere(
      (t) => t['id'] == 'bank-mellat.purchase.v1',
    ) as Map<String, dynamic>;
    final engine = TemplateEngine([
      {...template, 'id': 'later', 'priority': 10},
      {
        ...template,
        'id': 'first',
        'priority': 1,
        'unit': 'toman',
        'pattern': (template['pattern'] as String).replaceAll('ریال', 'تومان'),
      },
    ]);
    final result = engine.parse(
      'برداشت از حساب ۱۲۳۴ مبلغ ۲۵۰ تومان فروشگاه نمونه',
      bankId: 'bank-mellat',
      channel: 'sms',
    );
    expect(result!.templateId, 'first');
    expect(result.amountMinor, 2500);
    expect(result.fields['last4'], '1234');
  });
  test('006/T021 overflow fails without creating a ledger row', () async {
    await ingest(
      'overflow',
      'برداشت از حساب 1234 مبلغ 9223372036854775808 ریال فروشگاه نمونه',
    );
    expect((await db.select(db.rawMessages).getSingle()).parseStatus, 'failed');
    expect(await db.select(db.transactions).get(), isEmpty);
  });
  test(
    '006/T022 signed ignore rules drop promotions and purge OTP bodies',
    () async {
      await ingest('ad', 'تخفیف ویژه خرید ۵۰۰ ریال');
      await ingest('otp', 'رمز پویا خرید ۷۰۰ ریال');
      final raw = await db.select(db.rawMessages).get();
      expect(raw, hasLength(2));
      expect(raw.map((r) => r.parseStatus), everyElement('ignored'));
      expect(raw.singleWhere((r) => r.id == 'otp').body, isNull);
      expect(await db.select(db.transactions).get(), isEmpty);
    },
  );
  test('006/T022 fallback selects the largest event amount and routes it to review', () async {
    await ingest('unknown', 'برداشت ۱۰۰ ریال مبلغ ۲۰۰ تومان مانده: ۹۰۰۰ ریال');
    final txn = await db.select(db.transactions).getSingle();
    expect(txn.amountMinor, 2000);
    expect(txn.direction, 'debit');
    expect(txn.status, 'needs_review');
    expect(
      (await db.select(db.rawMessages).getSingle()).parseStatus,
      'fallback',
    );
    const parser = FallbackParser();
    expect(parser.parse('واریز ۱٬۲۳۴ ریال')!.direction, 'credit');
    expect(parser.parse('انتقال به کارت ۱۰۰ تومان')!.type, 'transfer_out');
    expect(parser.parse('خرید ۹۲۲۳۳۷۲۰۳۶۸۵۴۷۷۵۸۱ تومان'), isNull);
  });

  test(
    '006/T025 discovery separates bank and kind, normalizes account suffixes',
    () async {
      final discovery = AccountDiscovery(AccountRepository(db));
      Future<String?> resolve(String id, String bank, String kind) =>
          discovery.resolve(
            accountId: id,
            sender: 'sender',
            last4: '۱۲۳۴',
            templateBankId: bank,
            kind: kind,
          );
      expect(await resolve('a', 'bank-a', 'card'), 'a');
      expect(await resolve('again', 'bank-a', 'card'), 'a');
      expect(await resolve('b', 'bank-b', 'card'), 'b');
      expect(await resolve('deposit', 'bank-a', 'deposit'), 'deposit');
      expect(await resolve('cash', 'bank-a', 'cash'), isNull);
      expect(await db.select(db.accounts).get(), hasLength(3));
    },
  );
  test('006/T025 only a strictly newer message advances the reported balance', () async {
    String body(int amount, int balance) =>
        'بانک ملت\nبرداشت از حساب ****4567\nمبلغ: $amount ریال\nخرید پایانه فروش: نمونه\nمانده: $balance ریال';
    await ingest('first', body(100, 900));
    await ingest('late', body(200, 800), now - 1000);
    await ingest('equal', body(300, 700));
    final account = await db.select(db.accounts).getSingle();
    expect(account.bankId, 'bank-mellat');
    expect(account.reportedBalanceMinor, 900);
    await ingest('new', body(400, 500), now + 1000);
    expect(
      (await db.select(db.accounts).getSingle()).reportedBalanceMinor,
      500,
    );
  });
  test(
    '006/T026 template hints record provenance and misses enqueue review',
    () async {
      const TransactionClassifier classifier = TemplateHintClassifier();
      Future<Classification> classify(String? hint) => classifier.classify(
        CapturedTxnDraft(
          direction: 'debit',
          type: 'purchase',
          amountMinor: 100,
          merchantText: '',
          merchantKey: '',
          categoryHint: hint,
        ),
      );
      final hit = await classify('transport.ride_hailing');
      expect(hit.level, ClassLevel.deterministic);
      expect(hit.confidence, 1);
      expect(hit.categoryId, 'transport.ride_hailing');
      expect(hit.modelId, isNotEmpty);
      expect(hit.promptVersion, isNotEmpty);
      expect(hit.status, TxnStatus.auto);
      expect(hit.enqueueCloud, false);
      for (final hint in [null, '   ']) {
        final miss = await classify(hint);
        expect(miss.level, ClassLevel.none);
        expect(miss.status, TxnStatus.needsReview);
        expect(miss.enqueueCloud, true);
      }
    },
  );
  test('a known merchant settles only money that goes its way', () async {
    final classifier = CascadeClassifier(RuleRepository(db), {
      'دیجی کالا': 'shopping.online',
      'سود سپرده': 'income.interest',
      'کارت به کارت': 'transfer.to_person',
    });
    Future<Classification> classify(String merchant, String direction) =>
        classifier.classify(
          CapturedTxnDraft(
            direction: direction,
            type: 'other',
            amountMinor: 100,
            merchantText: merchant,
            merchantKey: merchant,
          ),
        );

    for (final (merchant, direction, category) in [
      ('دیجی کالا', 'debit', 'shopping.online'),
      ('سود سپرده', 'credit', 'income.interest'),
      ('کارت به کارت', 'debit', 'transfer.to_person'),
      ('کارت به کارت', 'credit', 'transfer.to_person'),
    ]) {
      expect((await classify(merchant, direction)).categoryId, category);
    }
    // Money back from a shop is no purchase. The server suggests a refund for it.
    for (final (merchant, direction) in [
      ('دیجی کالا', 'credit'),
      ('سود سپرده', 'debit'),
    ]) {
      final miss = await classify(merchant, direction);
      expect(miss.level, ClassLevel.none);
      expect(miss.enqueueCloud, true);
    }
  });
  test('007/T030 signed purchase fixture uses offline seed, rule override and queued miss', () async {
    final catalog = jsonDecode(
      await rootBundle.loadString('assets/catalog/bundle.v1.json'),
    );
    final template = (catalog['templates'] as List).singleWhere(
      (t) => t['id'] == 'bank-mellat.purchase.v1',
    );
    final fixture = template['fixtures'][0]['input'] as String;
    String body(String merchant, int amount) => fixture
        .replaceFirst('کافه لمیز', merchant)
        .replaceFirst('250,000', '$amount');
    await ingest('seed', body('اسنپ', 100));
    await RuleRepository(db)
        .upsertFromCorrection('اسنپ', 'transport.ride_hailing', id: 'rule');
    await ingest('rule', body('اسنپ', 200));
    await ingest('miss', body('فروشنده آزمایشی', 300));
    final rows = {
      for (final row in await db.select(db.transactions).get()) row.id: row,
    };
    expect(rows['seed-txn']!.classLevel, 'dictionary');
    expect(rows['rule-txn']!.classLevel, 'user_rule');
    expect(rows['seed-txn']!.status, 'auto');
    expect(rows['miss-txn']!.status, 'needs_review');
    expect(
      (await db.select(db.pendingClassifications).getSingle()).transactionId,
      'miss-txn',
    );
  });
}
