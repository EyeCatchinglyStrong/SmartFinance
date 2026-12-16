//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_table.g.dart';

class SyncTable extends EnumClass {

  @BuiltValueEnumConst(wireName: r'accounts')
  static const SyncTable accounts = _$accounts;
  @BuiltValueEnumConst(wireName: r'transactions')
  static const SyncTable transactions = _$transactions;
  @BuiltValueEnumConst(wireName: r'transaction_splits')
  static const SyncTable transactionSplits = _$transactionSplits;
  @BuiltValueEnumConst(wireName: r'user_categories')
  static const SyncTable userCategories = _$userCategories;
  @BuiltValueEnumConst(wireName: r'rules')
  static const SyncTable rules = _$rules;
  @BuiltValueEnumConst(wireName: r'budgets')
  static const SyncTable budgets = _$budgets;

  static Serializer<SyncTable> get serializer => _$syncTableSerializer;

  const SyncTable._(String name): super(name);

  static BuiltSet<SyncTable> get values => _$values;
  static SyncTable valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class SyncTableMixin = Object with _$SyncTableMixin;

