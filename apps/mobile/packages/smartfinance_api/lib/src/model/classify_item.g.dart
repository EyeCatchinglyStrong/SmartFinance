// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classify_item.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ClassifyItemDirectionEnum _$classifyItemDirectionEnum_debit =
    const ClassifyItemDirectionEnum._('debit');
const ClassifyItemDirectionEnum _$classifyItemDirectionEnum_credit =
    const ClassifyItemDirectionEnum._('credit');

ClassifyItemDirectionEnum _$classifyItemDirectionEnumValueOf(String name) {
  switch (name) {
    case 'debit':
      return _$classifyItemDirectionEnum_debit;
    case 'credit':
      return _$classifyItemDirectionEnum_credit;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ClassifyItemDirectionEnum> _$classifyItemDirectionEnumValues =
    BuiltSet<ClassifyItemDirectionEnum>(const <ClassifyItemDirectionEnum>[
  _$classifyItemDirectionEnum_debit,
  _$classifyItemDirectionEnum_credit,
]);

const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_purchase =
    const ClassifyItemTxnTypeEnum._('purchase');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_transferIn =
    const ClassifyItemTxnTypeEnum._('transferIn');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_transferOut =
    const ClassifyItemTxnTypeEnum._('transferOut');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_atm =
    const ClassifyItemTxnTypeEnum._('atm');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_fee =
    const ClassifyItemTxnTypeEnum._('fee');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_salary =
    const ClassifyItemTxnTypeEnum._('salary');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_refund =
    const ClassifyItemTxnTypeEnum._('refund');
const ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnum_other =
    const ClassifyItemTxnTypeEnum._('other');

ClassifyItemTxnTypeEnum _$classifyItemTxnTypeEnumValueOf(String name) {
  switch (name) {
    case 'purchase':
      return _$classifyItemTxnTypeEnum_purchase;
    case 'transferIn':
      return _$classifyItemTxnTypeEnum_transferIn;
    case 'transferOut':
      return _$classifyItemTxnTypeEnum_transferOut;
    case 'atm':
      return _$classifyItemTxnTypeEnum_atm;
    case 'fee':
      return _$classifyItemTxnTypeEnum_fee;
    case 'salary':
      return _$classifyItemTxnTypeEnum_salary;
    case 'refund':
      return _$classifyItemTxnTypeEnum_refund;
    case 'other':
      return _$classifyItemTxnTypeEnum_other;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ClassifyItemTxnTypeEnum> _$classifyItemTxnTypeEnumValues =
    BuiltSet<ClassifyItemTxnTypeEnum>(const <ClassifyItemTxnTypeEnum>[
  _$classifyItemTxnTypeEnum_purchase,
  _$classifyItemTxnTypeEnum_transferIn,
  _$classifyItemTxnTypeEnum_transferOut,
  _$classifyItemTxnTypeEnum_atm,
  _$classifyItemTxnTypeEnum_fee,
  _$classifyItemTxnTypeEnum_salary,
  _$classifyItemTxnTypeEnum_refund,
  _$classifyItemTxnTypeEnum_other,
]);

const ClassifyItemLocaleEnum _$classifyItemLocaleEnum_fa =
    const ClassifyItemLocaleEnum._('fa');
const ClassifyItemLocaleEnum _$classifyItemLocaleEnum_en =
    const ClassifyItemLocaleEnum._('en');

ClassifyItemLocaleEnum _$classifyItemLocaleEnumValueOf(String name) {
  switch (name) {
    case 'fa':
      return _$classifyItemLocaleEnum_fa;
    case 'en':
      return _$classifyItemLocaleEnum_en;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ClassifyItemLocaleEnum> _$classifyItemLocaleEnumValues =
    BuiltSet<ClassifyItemLocaleEnum>(const <ClassifyItemLocaleEnum>[
  _$classifyItemLocaleEnum_fa,
  _$classifyItemLocaleEnum_en,
]);

Serializer<ClassifyItemDirectionEnum> _$classifyItemDirectionEnumSerializer =
    _$ClassifyItemDirectionEnumSerializer();
Serializer<ClassifyItemTxnTypeEnum> _$classifyItemTxnTypeEnumSerializer =
    _$ClassifyItemTxnTypeEnumSerializer();
Serializer<ClassifyItemLocaleEnum> _$classifyItemLocaleEnumSerializer =
    _$ClassifyItemLocaleEnumSerializer();

class _$ClassifyItemDirectionEnumSerializer
    implements PrimitiveSerializer<ClassifyItemDirectionEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'debit': 'debit',
    'credit': 'credit',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'debit': 'debit',
    'credit': 'credit',
  };

  @override
  final Iterable<Type> types = const <Type>[ClassifyItemDirectionEnum];
  @override
  final String wireName = 'ClassifyItemDirectionEnum';

  @override
  Object serialize(Serializers serializers, ClassifyItemDirectionEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ClassifyItemDirectionEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ClassifyItemDirectionEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ClassifyItemTxnTypeEnumSerializer
    implements PrimitiveSerializer<ClassifyItemTxnTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'purchase': 'purchase',
    'transferIn': 'transfer_in',
    'transferOut': 'transfer_out',
    'atm': 'atm',
    'fee': 'fee',
    'salary': 'salary',
    'refund': 'refund',
    'other': 'other',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'purchase': 'purchase',
    'transfer_in': 'transferIn',
    'transfer_out': 'transferOut',
    'atm': 'atm',
    'fee': 'fee',
    'salary': 'salary',
    'refund': 'refund',
    'other': 'other',
  };

  @override
  final Iterable<Type> types = const <Type>[ClassifyItemTxnTypeEnum];
  @override
  final String wireName = 'ClassifyItemTxnTypeEnum';

  @override
  Object serialize(Serializers serializers, ClassifyItemTxnTypeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ClassifyItemTxnTypeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ClassifyItemTxnTypeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ClassifyItemLocaleEnumSerializer
    implements PrimitiveSerializer<ClassifyItemLocaleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'fa': 'fa',
    'en': 'en',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'fa': 'fa',
    'en': 'en',
  };

  @override
  final Iterable<Type> types = const <Type>[ClassifyItemLocaleEnum];
  @override
  final String wireName = 'ClassifyItemLocaleEnum';

  @override
  Object serialize(Serializers serializers, ClassifyItemLocaleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ClassifyItemLocaleEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ClassifyItemLocaleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ClassifyItem extends ClassifyItem {
  @override
  final String itemId;
  @override
  final String merchantText;
  @override
  final String merchantKey;
  @override
  final ClassifyItemDirectionEnum direction;
  @override
  final int amountBucket;
  @override
  final String? bankId;
  @override
  final ClassifyItemTxnTypeEnum txnType;
  @override
  final ClassifyItemLocaleEnum? locale;

  factory _$ClassifyItem([void Function(ClassifyItemBuilder)? updates]) =>
      (ClassifyItemBuilder()..update(updates))._build();

  _$ClassifyItem._(
      {required this.itemId,
      required this.merchantText,
      required this.merchantKey,
      required this.direction,
      required this.amountBucket,
      this.bankId,
      required this.txnType,
      this.locale})
      : super._();
  @override
  ClassifyItem rebuild(void Function(ClassifyItemBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ClassifyItemBuilder toBuilder() => ClassifyItemBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ClassifyItem &&
        itemId == other.itemId &&
        merchantText == other.merchantText &&
        merchantKey == other.merchantKey &&
        direction == other.direction &&
        amountBucket == other.amountBucket &&
        bankId == other.bankId &&
        txnType == other.txnType &&
        locale == other.locale;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, itemId.hashCode);
    _$hash = $jc(_$hash, merchantText.hashCode);
    _$hash = $jc(_$hash, merchantKey.hashCode);
    _$hash = $jc(_$hash, direction.hashCode);
    _$hash = $jc(_$hash, amountBucket.hashCode);
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jc(_$hash, txnType.hashCode);
    _$hash = $jc(_$hash, locale.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ClassifyItem')
          ..add('itemId', itemId)
          ..add('merchantText', merchantText)
          ..add('merchantKey', merchantKey)
          ..add('direction', direction)
          ..add('amountBucket', amountBucket)
          ..add('bankId', bankId)
          ..add('txnType', txnType)
          ..add('locale', locale))
        .toString();
  }
}

class ClassifyItemBuilder
    implements Builder<ClassifyItem, ClassifyItemBuilder> {
  _$ClassifyItem? _$v;

  String? _itemId;
  String? get itemId => _$this._itemId;
  set itemId(String? itemId) => _$this._itemId = itemId;

  String? _merchantText;
  String? get merchantText => _$this._merchantText;
  set merchantText(String? merchantText) => _$this._merchantText = merchantText;

  String? _merchantKey;
  String? get merchantKey => _$this._merchantKey;
  set merchantKey(String? merchantKey) => _$this._merchantKey = merchantKey;

  ClassifyItemDirectionEnum? _direction;
  ClassifyItemDirectionEnum? get direction => _$this._direction;
  set direction(ClassifyItemDirectionEnum? direction) =>
      _$this._direction = direction;

  int? _amountBucket;
  int? get amountBucket => _$this._amountBucket;
  set amountBucket(int? amountBucket) => _$this._amountBucket = amountBucket;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  ClassifyItemTxnTypeEnum? _txnType;
  ClassifyItemTxnTypeEnum? get txnType => _$this._txnType;
  set txnType(ClassifyItemTxnTypeEnum? txnType) => _$this._txnType = txnType;

  ClassifyItemLocaleEnum? _locale;
  ClassifyItemLocaleEnum? get locale => _$this._locale;
  set locale(ClassifyItemLocaleEnum? locale) => _$this._locale = locale;

  ClassifyItemBuilder() {
    ClassifyItem._defaults(this);
  }

  ClassifyItemBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _itemId = $v.itemId;
      _merchantText = $v.merchantText;
      _merchantKey = $v.merchantKey;
      _direction = $v.direction;
      _amountBucket = $v.amountBucket;
      _bankId = $v.bankId;
      _txnType = $v.txnType;
      _locale = $v.locale;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ClassifyItem other) {
    _$v = other as _$ClassifyItem;
  }

  @override
  void update(void Function(ClassifyItemBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ClassifyItem build() => _build();

  _$ClassifyItem _build() {
    final _$result = _$v ??
        _$ClassifyItem._(
          itemId: BuiltValueNullFieldError.checkNotNull(
              itemId, r'ClassifyItem', 'itemId'),
          merchantText: BuiltValueNullFieldError.checkNotNull(
              merchantText, r'ClassifyItem', 'merchantText'),
          merchantKey: BuiltValueNullFieldError.checkNotNull(
              merchantKey, r'ClassifyItem', 'merchantKey'),
          direction: BuiltValueNullFieldError.checkNotNull(
              direction, r'ClassifyItem', 'direction'),
          amountBucket: BuiltValueNullFieldError.checkNotNull(
              amountBucket, r'ClassifyItem', 'amountBucket'),
          bankId: bankId,
          txnType: BuiltValueNullFieldError.checkNotNull(
              txnType, r'ClassifyItem', 'txnType'),
          locale: locale,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
