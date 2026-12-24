import '../../features/crypto/secret_guard.dart';
import '../../ingestion/privacy/scrubber.dart';

typedef SyncRow = Map<String, Object?>;

/// Wire names only. Never copy a complete Drift row into a SyncRecord.
const _fields = {
  'accounts': {
    'kind',
    'bank_id',
    'initial_balance_minor',
    'reported_balance_minor',
    'reported_at',
    'is_primary',
    'archived_at',
    'color_token',
    'alias',
    'bin6',
    'last4',
  },
  'transactions': {
    'account_id',
    'occurred_at',
    'amount_minor',
    'currency',
    'direction',
    'type',
    'category_id',
    'user_category_id',
    'class_level',
    'status',
    'source',
    'transfer_group_id',
    'merchant_name',
    'merchant_key',
    'note',
    'reference_code',
  },
  'transaction_splits': {
    'transaction_id',
    'category_id',
    'user_category_id',
    'amount_minor',
    'is_business',
    'note',
  },
  'user_categories': {'parent_category_id', 'icon', 'color_token', 'name'},
  'rules': {
    'category_id',
    'user_category_id',
    'match_kind',
    'priority',
    'pattern',
  },
  'budgets': {
    'category_id',
    'user_category_id',
    'limit_amount_minor',
    'currency',
    'effective_from_ym',
    'removed_from_ym',
  },
};

String _local(String key) => switch (key) {
  'reported_at' => 'reported_balance_at',
  'merchant_name' => 'merchant_text',
  'pattern' => 'merchant_key',
  _ => key,
};

Never _invalid() => throw const FormatException('Invalid sync record');
final _uuid = RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$');
final _decimal = RegExp(r'^-?[0-9]{1,19}$');
final _sensitive = RegExp(
  r'0x[0-9a-f]{40}|\b(?:bc1[ac-hj-np-z02-9]{25,87}|[13][a-km-zA-HJ-NP-Z1-9]{25,34})\b|\bbearer\s+|\beyJ[\w-]+\.[\w-]+\.[\w-]+',
  caseSensitive: false,
);

Object _timestamp(Object? value, bool push) {
  if (push &&
      value is int &&
      value >= -8640000000000000 &&
      value <= 8640000000000000) {
    return DateTime.fromMillisecondsSinceEpoch(
      value,
      isUtc: true,
    ).toIso8601String();
  }
  if (!push && value is String) {
    final date = DateTime.tryParse(value);
    if (date != null && date.isUtc) return date.millisecondsSinceEpoch;
  }
  return _invalid();
}

class SyncMapper {
  final _scrubber = SmsScrubber(
    nameMarkers: ['به نام', 'صاحب حساب', 'نام گیرنده', 'نام فرستنده'],
  );

  SyncRow _metadata(SyncRow row, bool push) {
    final id = row['id'], version = row['version'], deleted = row['deleted_at'];
    if (id is! String ||
        !_uuid.hasMatch(id) ||
        version is! int ||
        version < 1) {
      _invalid();
    }
    return {
      'id': id,
      'version': version,
      'updated_at': _timestamp(row['updated_at'], push),
      'deleted_at': deleted == null ? null : _timestamp(deleted, push),
    };
  }

  SyncRow toRecord(String table, SyncRow row) {
    final allowed = _fields[table] ?? _invalid();
    final fields = <String, Object?>{};
    final counterparty = row['counterparty_name'];
    for (final key in allowed) {
      // Device rules match a normalized merchant key, never a regex.
      if (key == 'match_kind') {
        fields[key] = 'merchant_key';
        continue;
      }
      final column = _local(key);
      if (!row.containsKey(column)) continue;
      final value = _convert(key, row[column], true);
      // UUID digit groups can resemble an account number.
      if (value is String && key.endsWith('_id') && _uuid.hasMatch(value)) {
        fields[key] = value;
        continue;
      }
      if (value is String && !key.endsWith('_minor') && !key.endsWith('_at')) {
        if (_sensitive.hasMatch(value) || containsWalletSecret(value)) {
          _invalid();
        }
        final clean = _scrubber.scrub(
          value,
          counterparty: counterparty is String ? counterparty : null,
        );
        if (const {
          'alias',
          'merchant_name',
          'merchant_key',
          'note',
          'reference_code',
          'name',
          'pattern',
        }.contains(key)) {
          fields[key] = clean;
        } else {
          if (clean.contains('[redacted]')) _invalid();
          fields[key] = value;
        }
      } else {
        fields[key] = value;
      }
    }
    return {'table': table, ..._metadata(row, true), 'fields': fields};
  }

  /// Returns synchronized columns only. The engine handles local-only defaults,
  /// tombstones and the pull cursor separately.
  SyncRow fromRecord(SyncRow record) {
    final table = record['table'];
    final allowed = _fields[table] ?? _invalid();
    final fields = record['fields'];
    if (fields is! SyncRow || !allowed.containsAll(fields.keys)) _invalid();
    if (table == 'rules' &&
        fields.containsKey('pattern') &&
        fields['match_kind'] != 'merchant_key') {
      _invalid();
    }
    final row = _metadata(record, false);
    for (final entry in fields.entries) {
      if (entry.key == 'match_kind') {
        if (entry.value != 'merchant_key') _invalid();
        continue;
      }
      row[_local(entry.key)] = _convert(entry.key, entry.value, false);
    }
    return row;
  }

  Object? _convert(String key, Object? value, bool push) {
    if (value == null) return null;
    if (key.endsWith('_minor')) {
      if (push && value is int) return value.toString();
      if (!push && value is String && _decimal.hasMatch(value)) {
        return int.tryParse(value, radix: 10) ?? _invalid();
      }
      _invalid();
    }
    if (key.endsWith('_at')) return _timestamp(value, push);
    if (key == 'is_business' || key == 'is_primary') {
      if (push && value is int && (value == 0 || value == 1)) return value == 1;
      if (!push && value is bool) return value ? 1 : 0;
      _invalid();
    }
    if (key == 'priority' || key.endsWith('_ym')) {
      return value is int ? value : _invalid();
    }
    return value is String ? value : _invalid();
  }
}
