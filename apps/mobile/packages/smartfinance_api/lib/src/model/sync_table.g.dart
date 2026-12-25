// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_table.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SyncTable _$accounts = const SyncTable._('accounts');
const SyncTable _$transactions = const SyncTable._('transactions');
const SyncTable _$transactionSplits = const SyncTable._('transactionSplits');
const SyncTable _$userCategories = const SyncTable._('userCategories');
const SyncTable _$rules = const SyncTable._('rules');
const SyncTable _$budgets = const SyncTable._('budgets');

SyncTable _$valueOf(String name) {
  switch (name) {
    case 'accounts':
      return _$accounts;
    case 'transactions':
      return _$transactions;
    case 'transactionSplits':
      return _$transactionSplits;
    case 'userCategories':
      return _$userCategories;
    case 'rules':
      return _$rules;
    case 'budgets':
      return _$budgets;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SyncTable> _$values = BuiltSet<SyncTable>(const <SyncTable>[
  _$accounts,
  _$transactions,
  _$transactionSplits,
  _$userCategories,
  _$rules,
  _$budgets,
]);

class _$SyncTableMeta {
  const _$SyncTableMeta();
  SyncTable get accounts => _$accounts;
  SyncTable get transactions => _$transactions;
  SyncTable get transactionSplits => _$transactionSplits;
  SyncTable get userCategories => _$userCategories;
  SyncTable get rules => _$rules;
  SyncTable get budgets => _$budgets;
  SyncTable valueOf(String name) => _$valueOf(name);
  BuiltSet<SyncTable> get values => _$values;
}

abstract class _$SyncTableMixin {
  // ignore: non_constant_identifier_names
  _$SyncTableMeta get SyncTable => const _$SyncTableMeta();
}

Serializer<SyncTable> _$syncTableSerializer = _$SyncTableSerializer();

class _$SyncTableSerializer implements PrimitiveSerializer<SyncTable> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'accounts': 'accounts',
    'transactions': 'transactions',
    'transactionSplits': 'transaction_splits',
    'userCategories': 'user_categories',
    'rules': 'rules',
    'budgets': 'budgets',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'accounts': 'accounts',
    'transactions': 'transactions',
    'transaction_splits': 'transactionSplits',
    'user_categories': 'userCategories',
    'rules': 'rules',
    'budgets': 'budgets',
  };

  @override
  final Iterable<Type> types = const <Type>[SyncTable];
  @override
  final String wireName = 'SyncTable';

  @override
  Object serialize(Serializers serializers, SyncTable object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SyncTable deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SyncTable.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
