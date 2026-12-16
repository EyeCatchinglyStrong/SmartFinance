// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_expense.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SpaceExpenseSplitTypeEnum _$spaceExpenseSplitTypeEnum_equal =
    const SpaceExpenseSplitTypeEnum._('equal');
const SpaceExpenseSplitTypeEnum _$spaceExpenseSplitTypeEnum_exact =
    const SpaceExpenseSplitTypeEnum._('exact');
const SpaceExpenseSplitTypeEnum _$spaceExpenseSplitTypeEnum_percent =
    const SpaceExpenseSplitTypeEnum._('percent');

SpaceExpenseSplitTypeEnum _$spaceExpenseSplitTypeEnumValueOf(String name) {
  switch (name) {
    case 'equal':
      return _$spaceExpenseSplitTypeEnum_equal;
    case 'exact':
      return _$spaceExpenseSplitTypeEnum_exact;
    case 'percent':
      return _$spaceExpenseSplitTypeEnum_percent;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SpaceExpenseSplitTypeEnum> _$spaceExpenseSplitTypeEnumValues =
    BuiltSet<SpaceExpenseSplitTypeEnum>(const <SpaceExpenseSplitTypeEnum>[
  _$spaceExpenseSplitTypeEnum_equal,
  _$spaceExpenseSplitTypeEnum_exact,
  _$spaceExpenseSplitTypeEnum_percent,
]);

Serializer<SpaceExpenseSplitTypeEnum> _$spaceExpenseSplitTypeEnumSerializer =
    _$SpaceExpenseSplitTypeEnumSerializer();

class _$SpaceExpenseSplitTypeEnumSerializer
    implements PrimitiveSerializer<SpaceExpenseSplitTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'equal': 'equal',
    'exact': 'exact',
    'percent': 'percent',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'equal': 'equal',
    'exact': 'exact',
    'percent': 'percent',
  };

  @override
  final Iterable<Type> types = const <Type>[SpaceExpenseSplitTypeEnum];
  @override
  final String wireName = 'SpaceExpenseSplitTypeEnum';

  @override
  Object serialize(Serializers serializers, SpaceExpenseSplitTypeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SpaceExpenseSplitTypeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SpaceExpenseSplitTypeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SpaceExpense extends SpaceExpense {
  @override
  final String id;
  @override
  final String description;
  @override
  final Money total;
  @override
  final String paidByMemberId;
  @override
  final String createdByMemberId;
  @override
  final DateTime occurredAt;
  @override
  final SpaceExpenseSplitTypeEnum splitType;
  @override
  final BuiltList<SpaceExpenseShare> shares;

  factory _$SpaceExpense([void Function(SpaceExpenseBuilder)? updates]) =>
      (SpaceExpenseBuilder()..update(updates))._build();

  _$SpaceExpense._(
      {required this.id,
      required this.description,
      required this.total,
      required this.paidByMemberId,
      required this.createdByMemberId,
      required this.occurredAt,
      required this.splitType,
      required this.shares})
      : super._();
  @override
  SpaceExpense rebuild(void Function(SpaceExpenseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceExpenseBuilder toBuilder() => SpaceExpenseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceExpense &&
        id == other.id &&
        description == other.description &&
        total == other.total &&
        paidByMemberId == other.paidByMemberId &&
        createdByMemberId == other.createdByMemberId &&
        occurredAt == other.occurredAt &&
        splitType == other.splitType &&
        shares == other.shares;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, total.hashCode);
    _$hash = $jc(_$hash, paidByMemberId.hashCode);
    _$hash = $jc(_$hash, createdByMemberId.hashCode);
    _$hash = $jc(_$hash, occurredAt.hashCode);
    _$hash = $jc(_$hash, splitType.hashCode);
    _$hash = $jc(_$hash, shares.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceExpense')
          ..add('id', id)
          ..add('description', description)
          ..add('total', total)
          ..add('paidByMemberId', paidByMemberId)
          ..add('createdByMemberId', createdByMemberId)
          ..add('occurredAt', occurredAt)
          ..add('splitType', splitType)
          ..add('shares', shares))
        .toString();
  }
}

class SpaceExpenseBuilder
    implements Builder<SpaceExpense, SpaceExpenseBuilder> {
  _$SpaceExpense? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  MoneyBuilder? _total;
  MoneyBuilder get total => _$this._total ??= MoneyBuilder();
  set total(MoneyBuilder? total) => _$this._total = total;

  String? _paidByMemberId;
  String? get paidByMemberId => _$this._paidByMemberId;
  set paidByMemberId(String? paidByMemberId) =>
      _$this._paidByMemberId = paidByMemberId;

  String? _createdByMemberId;
  String? get createdByMemberId => _$this._createdByMemberId;
  set createdByMemberId(String? createdByMemberId) =>
      _$this._createdByMemberId = createdByMemberId;

  DateTime? _occurredAt;
  DateTime? get occurredAt => _$this._occurredAt;
  set occurredAt(DateTime? occurredAt) => _$this._occurredAt = occurredAt;

  SpaceExpenseSplitTypeEnum? _splitType;
  SpaceExpenseSplitTypeEnum? get splitType => _$this._splitType;
  set splitType(SpaceExpenseSplitTypeEnum? splitType) =>
      _$this._splitType = splitType;

  ListBuilder<SpaceExpenseShare>? _shares;
  ListBuilder<SpaceExpenseShare> get shares =>
      _$this._shares ??= ListBuilder<SpaceExpenseShare>();
  set shares(ListBuilder<SpaceExpenseShare>? shares) => _$this._shares = shares;

  SpaceExpenseBuilder() {
    SpaceExpense._defaults(this);
  }

  SpaceExpenseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _description = $v.description;
      _total = $v.total.toBuilder();
      _paidByMemberId = $v.paidByMemberId;
      _createdByMemberId = $v.createdByMemberId;
      _occurredAt = $v.occurredAt;
      _splitType = $v.splitType;
      _shares = $v.shares.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceExpense other) {
    _$v = other as _$SpaceExpense;
  }

  @override
  void update(void Function(SpaceExpenseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceExpense build() => _build();

  _$SpaceExpense _build() {
    _$SpaceExpense _$result;
    try {
      _$result = _$v ??
          _$SpaceExpense._(
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'SpaceExpense', 'id'),
            description: BuiltValueNullFieldError.checkNotNull(
                description, r'SpaceExpense', 'description'),
            total: total.build(),
            paidByMemberId: BuiltValueNullFieldError.checkNotNull(
                paidByMemberId, r'SpaceExpense', 'paidByMemberId'),
            createdByMemberId: BuiltValueNullFieldError.checkNotNull(
                createdByMemberId, r'SpaceExpense', 'createdByMemberId'),
            occurredAt: BuiltValueNullFieldError.checkNotNull(
                occurredAt, r'SpaceExpense', 'occurredAt'),
            splitType: BuiltValueNullFieldError.checkNotNull(
                splitType, r'SpaceExpense', 'splitType'),
            shares: shares.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'total';
        total.build();

        _$failedField = 'shares';
        shares.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SpaceExpense', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
