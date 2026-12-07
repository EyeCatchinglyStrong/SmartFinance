import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../ingestion/privacy/merchant_key.dart';
import 'app_database.dart';

Future<void> resetDemoPersona(AppDatabase db) async {
  if (!AppConfig.demoMode) throw StateError('Demo mode required');
  final data = jsonDecode(
    await rootBundle.loadString('assets/catalog/demo-persona-arash.json'),
  ) as Map<String, dynamic>;
  final now = DateTime.now();
  final stamp = now.millisecondsSinceEpoch;
  const categories = {
    'food_delivery': 'food.delivery',
    'cafe': 'food.cafe',
    'groceries': 'food.groceries',
    'telecom': 'bills.mobile',
    'salary': 'income.salary',
    'utilities': 'bills.utilities',
  };
  await db.transaction(() async {
    for (final account in data['accounts']) {
      final last4 = (account['masked_pan'] as String)
          .replaceAllMapped(
            RegExp('[۰-۹٠-٩]'),
            (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
          )
          .replaceAll(RegExp('[^0-9]'), '');
      await db
          .into(db.accounts)
          .insertOnConflictUpdate(
            AccountsCompanion.insert(
              id: account['id'],
              kind: 'card',
              alias: Value(account['title']),
              bankId: Value(account['bank_code']),
              last4: Value(last4),
              reportedBalanceMinor: Value(account['balance_minor']),
              reportedBalanceAt: Value(stamp),
              deletedAt: const Value(null),
              archivedAt: const Value(null),
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
    }
    for (final wallet in data['crypto_wallets']) {
      await db
          .into(db.cryptoWallets)
          .insertOnConflictUpdate(
            CryptoWalletsCompanion.insert(
              id: wallet['id'],
              chain: wallet['chain'],
              network: wallet['network'],
              address: wallet['address'],
              label: wallet['label'],
              deletedAt: const Value(null),
              createdAt: stamp,
              updatedAt: stamp,
            ),
          );
    }
    var order = 0;
    for (final tx in [...data['transactions'], ...data['review_queue']]) {
      final category = tx['category_id'] ?? tx['suggested_category_id'];
      final occurred = now
          .subtract(Duration(days: tx['days_ago'], minutes: order++))
          .millisecondsSinceEpoch;
      await db
          .into(db.transactions)
          .insertOnConflictUpdate(
            TransactionsCompanion.insert(
              id: tx['id'],
              accountId: Value(tx['account_id']),
              occurredAt: occurred,
              capturedAt: occurred,
              amountMinor: tx['amount_minor'],
              direction: tx['direction'],
              type: category == 'salary' ? 'salary' : 'purchase',
              merchantText: Value(tx['merchant']),
              merchantKey: Value(merchantKey(tx['merchant'])),
              categoryId: Value(categories[category] ?? category),
              classLevel: Value(tx['level']),
              confidence: Value((tx['confidence'] as num).toDouble()),
              modelId: const Value('demo-fixture'),
              promptVersion: const Value('v1'),
              status: tx['status'],
              source: 'sms',
              fingerprint: 'demo-${tx['id']}',
              deletedAt: const Value(null),
              note: const Value(null),
              createdAt: occurred,
              updatedAt: stamp,
            ),
          );
    }
  });
}
