// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_settlement_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CreateSettlementRequestMethodEnum
    _$createSettlementRequestMethodEnum_cardToCard =
    const CreateSettlementRequestMethodEnum._('cardToCard');
const CreateSettlementRequestMethodEnum
    _$createSettlementRequestMethodEnum_payaSatna =
    const CreateSettlementRequestMethodEnum._('payaSatna');
const CreateSettlementRequestMethodEnum
    _$createSettlementRequestMethodEnum_cash =
    const CreateSettlementRequestMethodEnum._('cash');
const CreateSettlementRequestMethodEnum
    _$createSettlementRequestMethodEnum_other =
    const CreateSettlementRequestMethodEnum._('other');

CreateSettlementRequestMethodEnum _$createSettlementRequestMethodEnumValueOf(
    String name) {
  switch (name) {
    case 'cardToCard':
      return _$createSettlementRequestMethodEnum_cardToCard;
    case 'payaSatna':
      return _$createSettlementRequestMethodEnum_payaSatna;
    case 'cash':
      return _$createSettlementRequestMethodEnum_cash;
    case 'other':
      return _$createSettlementRequestMethodEnum_other;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CreateSettlementRequestMethodEnum>
    _$createSettlementRequestMethodEnumValues = BuiltSet<
        CreateSettlementRequestMethodEnum>(const <CreateSettlementRequestMethodEnum>[
  _$createSettlementRequestMethodEnum_cardToCard,
  _$createSettlementRequestMethodEnum_payaSatna,
  _$createSettlementRequestMethodEnum_cash,
  _$createSettlementRequestMethodEnum_other,
]);

Serializer<CreateSettlementRequestMethodEnum>
    _$createSettlementRequestMethodEnumSerializer =
    _$CreateSettlementRequestMethodEnumSerializer();

class _$CreateSettlementRequestMethodEnumSerializer
    implements PrimitiveSerializer<CreateSettlementRequestMethodEnum> {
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
  final Iterable<Type> types = const <Type>[CreateSettlementRequestMethodEnum];
  @override
  final String wireName = 'CreateSettlementRequestMethodEnum';

  @override
  Object serialize(
          Serializers serializers, CreateSettlementRequestMethodEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CreateSettlementRequestMethodEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CreateSettlementRequestMethodEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CreateSettlementRequest extends CreateSettlementRequest {
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final Money amount;
  @override
  final CreateSettlementRequestMethodEnum? method;

  factory _$CreateSettlementRequest(
          [void Function(CreateSettlementRequestBuilder)? updates]) =>
      (CreateSettlementRequestBuilder()..update(updates))._build();

  _$CreateSettlementRequest._(
      {required this.fromMemberId,
      required this.toMemberId,
      required this.amount,
      this.method})
      : super._();
  @override
  CreateSettlementRequest rebuild(
          void Function(CreateSettlementRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CreateSettlementRequestBuilder toBuilder() =>
      CreateSettlementRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateSettlementRequest &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amount == other.amount &&
        method == other.method;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, method.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateSettlementRequest')
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amount', amount)
          ..add('method', method))
        .toString();
  }
}

class CreateSettlementRequestBuilder
    implements
        Builder<CreateSettlementRequest, CreateSettlementRequestBuilder> {
  _$CreateSettlementRequest? _$v;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(String? fromMemberId) => _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(String? toMemberId) => _$this._toMemberId = toMemberId;

  MoneyBuilder? _amount;
  MoneyBuilder get amount => _$this._amount ??= MoneyBuilder();
  set amount(MoneyBuilder? amount) => _$this._amount = amount;

  CreateSettlementRequestMethodEnum? _method;
  CreateSettlementRequestMethodEnum? get method => _$this._method;
  set method(CreateSettlementRequestMethodEnum? method) =>
      _$this._method = method;

  CreateSettlementRequestBuilder() {
    CreateSettlementRequest._defaults(this);
  }

  CreateSettlementRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amount = $v.amount.toBuilder();
      _method = $v.method;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateSettlementRequest other) {
    _$v = other as _$CreateSettlementRequest;
  }

  @override
  void update(void Function(CreateSettlementRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateSettlementRequest build() => _build();

  _$CreateSettlementRequest _build() {
    _$CreateSettlementRequest _$result;
    try {
      _$result = _$v ??
          _$CreateSettlementRequest._(
            fromMemberId: BuiltValueNullFieldError.checkNotNull(
                fromMemberId, r'CreateSettlementRequest', 'fromMemberId'),
            toMemberId: BuiltValueNullFieldError.checkNotNull(
                toMemberId, r'CreateSettlementRequest', 'toMemberId'),
            amount: amount.build(),
            method: method,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'amount';
        amount.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CreateSettlementRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
