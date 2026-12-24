import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/sync/sync_mapper.dart';

const id = '01912345-1234-7123-8123-123456789abc';
const base = {'id': id, 'version': 2, 'updated_at': 1000, 'deleted_at': null};
const time = '1970-01-01T00:00:01.000Z';
const fixtures = <String, (Map<String, Object?>, Map<String, Object?>)>{
  'accounts': (
    {
      'kind': 'card',
      'bank_id': 'b',
      'initial_balance_minor': -5,
      'reported_balance_minor': null,
      'reported_balance_at': 1000,
      'is_primary': 1,
      'archived_at': null,
      'color_token': 'ink',
      'alias': 'daily',
      'bin6': '123456',
      'last4': '0001',
    },
    {
      'kind': 'card',
      'bank_id': 'b',
      'initial_balance_minor': '-5',
      'reported_balance_minor': null,
      'reported_at': time,
      'is_primary': true,
      'archived_at': null,
      'color_token': 'ink',
      'alias': 'daily',
      'bin6': '123456',
      'last4': '0001',
    },
  ),
  'transactions': (
    {
      'account_id': id,
      'occurred_at': 1000,
      'amount_minor': 9223372036854775807,
      'currency': 'IRR',
      'direction': 'debit',
      'type': 'purchase',
      'category_id': 'food',
      'user_category_id': null,
      'class_level': 'manual',
      'status': 'confirmed',
      'source': 'manual',
      'transfer_group_id': null,
      'merchant_text': 'shop',
      'merchant_key': 'shop',
      'note': 'tea',
      'reference_code': 'abc',
    },
    {
      'account_id': id,
      'occurred_at': time,
      'amount_minor': '9223372036854775807',
      'currency': 'IRR',
      'direction': 'debit',
      'type': 'purchase',
      'category_id': 'food',
      'user_category_id': null,
      'class_level': 'manual',
      'status': 'confirmed',
      'source': 'manual',
      'transfer_group_id': null,
      'merchant_name': 'shop',
      'merchant_key': 'shop',
      'note': 'tea',
      'reference_code': 'abc',
    },
  ),
  'transaction_splits': (
    {
      'transaction_id': id,
      'category_id': 'food',
      'user_category_id': null,
      'amount_minor': 50,
      'is_business': 0,
      'note': null,
    },
    {
      'transaction_id': id,
      'category_id': 'food',
      'user_category_id': null,
      'amount_minor': '50',
      'is_business': false,
      'note': null,
    },
  ),
  'user_categories': (
    {
      'parent_category_id': 'food',
      'icon': 'cup',
      'color_token': 'ink',
      'name': 'tea',
    },
    {
      'parent_category_id': 'food',
      'icon': 'cup',
      'color_token': 'ink',
      'name': 'tea',
    },
  ),
  'rules': (
    {
      'category_id': 'food',
      'user_category_id': null,
      'merchant_key': 'shop',
      'priority': 10,
    },
    {
      'category_id': 'food',
      'user_category_id': null,
      'match_kind': 'merchant_key',
      'pattern': 'shop',
      'priority': 10,
    },
  ),
  'budgets': (
    {
      'category_id': 'food',
      'user_category_id': null,
      'limit_amount_minor': 100,
      'currency': 'IRR',
      'effective_from_ym': 140501,
      'removed_from_ym': null,
    },
    {
      'category_id': 'food',
      'user_category_id': null,
      'limit_amount_minor': '100',
      'currency': 'IRR',
      'effective_from_ym': 140501,
      'removed_from_ym': null,
    },
  ),
};

void main() {
  final mapper = SyncMapper();
  for (final entry in fixtures.entries) {
    test(
      '${entry.key} has exact wire fields and round trips without local secrets',
      () {
        final (local, fields) = entry.value;
        final row = {...base, ...local};
        final record = mapper.toRecord(entry.key, {
          ...row,
          'raw_sms': 'SMS_MARKER',
          'body': 'SMS_MARKER',
          'counterparty_name': 'NAME_MARKER',
          'crypto_address': 'ADDRESS_MARKER',
          'access_token': 'TOKEN_MARKER',
          'fingerprint': 'LOCAL_MARKER',
        });
        final encoded = jsonEncode(record);
        expect(encoded, isNot(contains('_MARKER')));
        expect(jsonDecode(encoded), {
          'table': entry.key,
          'id': id,
          'version': 2,
          'updated_at': time,
          'deleted_at': null,
          'fields': fields,
        });
        expect(mapper.fromRecord({...record, 'server_seq': '7'}), row);
      },
    );
  }
  test('rejects unknown tables and untrusted fields', () {
    for (final name in [
      'crypto_wallets',
      'raw_messages',
      'app_settings',
      'unknown',
    ]) {
      expect(() => mapper.toRecord(name, base), throwsFormatException);
      expect(() => mapper.fromRecord({'table': name}), throwsFormatException);
    }
    final record = mapper.toRecord('accounts', {
      ...base,
      ...fixtures['accounts']!.$1,
    });
    for (final value in [1.5, '9223372036854775808', '1e3', 1]) {
      expect(
        () => mapper.fromRecord({
          ...record,
          'fields': {'initial_balance_minor': value},
        }),
        throwsFormatException,
      );
    }
    expect(
      () => mapper.fromRecord({
        ...record,
        'fields': {'raw_sms': 'x'},
      }),
      throwsFormatException,
    );
    expect(
      () => mapper.toRecord('accounts', {
        ...base,
        'alias': {'token': 'secret'},
      }),
      throwsFormatException,
    );
  });
  test(
    'scrubs counterparty and card in free text, blocks wallet and token values',
    () {
      final record = mapper.toRecord('transactions', {
        ...base,
        'counterparty_name': 'Test Person',
        'note': 'Test Person 4111111111111111',
        'deleted_at': 1000,
      });
      expect(record['deleted_at'], time);
      expect(record['fields'], {'note': '[redacted] [redacted]'});
      for (final note in [
        '0x1234567890123456789012345678901234567890',
        'Bearer synthetic-token',
      ]) {
        expect(
          () => mapper.toRecord('transactions', {...base, 'note': note}),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'rejects unsupported rule patterns, floating money and local timestamps',
    () {
      final rule = mapper.toRecord('rules', {
        ...base,
        ...fixtures['rules']!.$1,
      });
      for (final fields in [
        {'pattern': 'text'},
        {'match_kind': 'contains', 'pattern': 'text'},
      ]) {
        expect(
          () => mapper.fromRecord({...rule, 'fields': fields}),
          throwsFormatException,
        );
      }
      expect(
        () => mapper.toRecord('transactions', {...base, 'amount_minor': 1.5}),
        throwsFormatException,
      );
      expect(
        () => mapper.fromRecord({...rule, 'updated_at': '2026-01-01T10:00:00'}),
        throwsFormatException,
      );
    },
  );
}
