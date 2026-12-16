// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settlement.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SettlementMethodEnum _$settlementMethodEnum_cardToCard =
    const SettlementMethodEnum._('cardToCard');
const SettlementMethodEnum _$settlementMethodEnum_payaSatna =
    const SettlementMethodEnum._('payaSatna');
const SettlementMethodEnum _$settlementMethodEnum_cash =
    const SettlementMethodEnum._('cash');
const SettlementMethodEnum _$settlementMethodEnum_other =
    const SettlementMethodEnum._('other');

SettlementMethodEnum _$settlementMethodEnumValueOf(String name) {
  switch (name) {
    case 'cardToCard':
      return _$settlementMethodEnum_cardToCard;
    case 'payaSatna':
      return _$settlementMethodEnum_payaSatna;
    case 'cash':
      return _$settlementMethodEnum_cash;
    case 'other':
      return _$settlementMethodEnum_other;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SettlementMethodEnum> _$settlementMethodEnumValues =
    BuiltSet<SettlementMethodEnum>(const <SettlementMethodEnum>[
  _$settlementMethodEnum_cardToCard,
  _$settlementMethodEnum_payaSatna,
  _$settlementMethodEnum_cash,
  _$settlementMethodEnum_other,
]);

const SettlementStatusEnum _$settlementStatusEnum_pending =
    const SettlementStatusEnum._('pending');
const SettlementStatusEnum _$settlementStatusEnum_confirmed =
    const SettlementStatusEnum._('confirmed');
const SettlementStatusEnum _$settlementStatusEnum_cancelled =
    const SettlementStatusEnum._('cancelled');

SettlementStatusEnum _$settlementStatusEnumValueOf(String name) {
  switch (name) {
    case 'pending':
      return _$settlementStatusEnum_pending;
    case 'confirmed':
      return _$settlementStatusEnum_confirmed;
    case 'cancelled':
      return _$settlementStatusEnum_cancelled;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SettlementStatusEnum> _$settlementStatusEnumValues =
    BuiltSet<SettlementStatusEnum>(const <SettlementStatusEnum>[
  _$settlementStatusEnum_pending,
  _$settlementStatusEnum_confirmed,
  _$settlementStatusEnum_cancelled,
]);

Serializer<SettlementMethodEnum> _$settlementMethodEnumSerializer =
    _$SettlementMethodEnumSerializer();
Serializer<SettlementStatusEnum> _$settlementStatusEnumSerializer =
    _$SettlementStatusEnumSerializer();

class _$SettlementMethodEnumSerializer
    implements PrimitiveSerializer<SettlementMethodEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'cardToCard': 'card_to_card',
    'payaSatna': 'paya_satna',
    'cash': 'cash',
    'other': 'other',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'card_to_card': 'cardToCard',
    'paya_satna': 'payaSatna',
    'cash': 'cash',
    'other': 'other',
  };

  @override
  final Iterable<Type> types = const <Type>[SettlementMethodEnum];
  @override
  final String wireName = 'SettlementMethodEnum';

  @override
  Object serialize(Serializers serializers, SettlementMethodEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SettlementMethodEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SettlementMethodEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SettlementStatusEnumSerializer
    implements PrimitiveSerializer<SettlementStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'pending': 'pending',
    'confirmed': 'confirmed',
    'cancelled': 'cancelled',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'pending': 'pending',
    'confirmed': 'confirmed',
    'cancelled': 'cancelled',
  };

  @override
  final Iterable<Type> types = const <Type>[SettlementStatusEnum];
  @override
  final String wireName = 'SettlementStatusEnum';

  @override
  Object serialize(Serializers serializers, SettlementStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SettlementStatusEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SettlementStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$Settlement extends Settlement {
  @override
  final String id;
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final Money amount;
  @override
  final SettlementMethodEnum? method;
  @override
  final SettlementStatusEnum status;
  @override
  final DateTime createdAt;
  @override
  final DateTime? confirmedAt;

  factory _$Settlement([void Function(SettlementBuilder)? updates]) =>
      (SettlementBuilder()..update(updates))._build();

  _$Settlement._(
      {required this.id,
      required this.fromMemberId,
      required this.toMemberId,
      required this.amount,
      this.method,
      required this.status,
      required this.createdAt,
      this.confirmedAt})
      : super._();
  @override
  Settlement rebuild(void Function(SettlementBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SettlementBuilder toBuilder() => SettlementBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Settlement &&
        id == other.id &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        method == other.method &&
        status == other.status &&
        createdAt == other.createdAt &&
        confirmedAt == other.confirmedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, method.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jc(_$hash, confirmedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Settlement')
          ..add('id', id)
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('method', method)
          ..add('status', status)
          ..add('createdAt', createdAt)
          ..add('confirmedAt', confirmedAt))
        .toString();
  }
}

class SettlementBuilder implements Builder<Settlement, SettlementBuilder> {
  _$Settlement? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(String? fromMemberId) => _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(String? toMemberId) => _$this._toMemberId = toMemberId;

  MoneyBuilder? _amount;
  MoneyBuilder get amount => _$this._amount ??= MoneyBuilder();
  set amount(MoneyBuilder? amount) => _$this._amount = amount;

  SettlementMethodEnum? _method;
  SettlementMethodEnum? get method => _$this._method;
  set method(SettlementMethodEnum? method) => _$this._method = method;

  SettlementStatusEnum? _status;
  SettlementStatusEnum? get status => _$this._status;
  set status(SettlementStatusEnum? status) => _$this._status = status;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  DateTime? _confirmedAt;
  DateTime? get confirmedAt => _$this._confirmedAt;
  set confirmedAt(DateTime? confirmedAt) => _$this._confirmedAt = confirmedAt;

  SettlementBuilder() {
    Settlement._defaults(this);
  }

  SettlementBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount.toBuilder();
      _method = $v.method;
      _status = $v.status;
      _createdAt = $v.createdAt;
      _confirmedAt = $v.confirmedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Settlement other) {
    _$v = other as _$Settlement;
  }

  @override
  void update(void Function(SettlementBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Settlement build() => _build();

  _$Settlement _build() {
    _$Settlement _$result;
    try {
      _$result = _$v ??
          _$Settlement._(
            id: BuiltValueNullFieldError.checkNotNull(id, r'Settlement', 'id'),
            fromMemberId: BuiltValueNullFieldError.checkNotNull(
                fromMemberId, r'Settlement', 'fromMemberId'),
            toMemberId: BuiltValueNullFieldError.checkNotNull(
                toMemberId, r'Settlement', 'toMemberId'),
            amount: amount.build(),
            method: method,
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'Settlement', 'status'),
            createdAt: BuiltValueNullFieldError.checkNotNull(
                createdAt, r'Settlement', 'createdAt'),
            confirmedAt: confirmedAt,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'amount';
        amount.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'Settlement', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
