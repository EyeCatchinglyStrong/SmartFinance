// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'interpret_response_filter.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const InterpretResponseFilterDirectionEnum
    _$interpretResponseFilterDirectionEnum_debit =
    const InterpretResponseFilterDirectionEnum._('debit');
const InterpretResponseFilterDirectionEnum
    _$interpretResponseFilterDirectionEnum_credit =
    const InterpretResponseFilterDirectionEnum._('credit');
const InterpretResponseFilterDirectionEnum
    _$interpretResponseFilterDirectionEnum_empty =
    const InterpretResponseFilterDirectionEnum._('empty');

InterpretResponseFilterDirectionEnum
    _$interpretResponseFilterDirectionEnumValueOf(String name) {
  switch (name) {
    case 'debit':
      return _$interpretResponseFilterDirectionEnum_debit;
    case 'credit':
      return _$interpretResponseFilterDirectionEnum_credit;
    case 'empty':
      return _$interpretResponseFilterDirectionEnum_empty;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<InterpretResponseFilterDirectionEnum>
    _$interpretResponseFilterDirectionEnumValues = BuiltSet<
        InterpretResponseFilterDirectionEnum>(const <InterpretResponseFilterDirectionEnum>[
  _$interpretResponseFilterDirectionEnum_debit,
  _$interpretResponseFilterDirectionEnum_credit,
  _$interpretResponseFilterDirectionEnum_empty,
]);

Serializer<InterpretResponseFilterDirectionEnum>
    _$interpretResponseFilterDirectionEnumSerializer =
    _$InterpretResponseFilterDirectionEnumSerializer();

class _$InterpretResponseFilterDirectionEnumSerializer
    implements PrimitiveSerializer<InterpretResponseFilterDirectionEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'debit': 'debit',
    'credit': 'credit',
    'empty': '',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'debit': 'debit',
    'credit': 'credit',
    '': 'empty',
  };

  @override
  final Iterable<Type> types = const <Type>[
    InterpretResponseFilterDirectionEnum
  ];
  @override
  final String wireName = 'InterpretResponseFilterDirectionEnum';

  @override
  Object serialize(
          Serializers serializers, InterpretResponseFilterDirectionEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  InterpretResponseFilterDirectionEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      InterpretResponseFilterDirectionEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$InterpretResponseFilter extends InterpretResponseFilter {
  @override
  final BuiltList<String>? categoryIds;
  @override
  final BuiltList<InterpretResponseFilterMerchantsInner>? merchants;
  @override
  final InterpretResponseFilterDirectionEnum? direction;
  @override
  final String? jalaliFrom;
  @override
  final String? jalaliTo;
  @override
  final String? amountMinMinor;
  @override
  final String? amountMaxMinor;
  @override
  final BuiltList<String>? textTerms;

  factory _$InterpretResponseFilter(
          [void Function(InterpretResponseFilterBuilder)? updates]) =>
      (InterpretResponseFilterBuilder()..update(updates))._build();

  _$InterpretResponseFilter._(
      {this.categoryIds,
      this.merchants,
      this.direction,
      this.jalaliFrom,
      this.jalaliTo,
      this.amountMinMinor,
      this.amountMaxMinor,
      this.textTerms})
      : super._();
  @override
  InterpretResponseFilter rebuild(
          void Function(InterpretResponseFilterBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  InterpretResponseFilterBuilder toBuilder() =>
      InterpretResponseFilterBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InterpretResponseFilter &&
        categoryIds == other.categoryIds &&
        merchants == other.merchants &&
        direction == other.direction &&
        jalaliFrom == other.jalaliFrom &&
        jalaliTo == other.jalaliTo &&
        amountMinMinor == other.amountMinMinor &&
        amountMaxMinor == other.amountMaxMinor &&
        textTerms == other.textTerms;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, categoryIds.hashCode);
    _$hash = $jc(_$hash, merchants.hashCode);
    _$hash = $jc(_$hash, direction.hashCode);
    _$hash = $jc(_$hash, jalaliFrom.hashCode);
    _$hash = $jc(_$hash, jalaliTo.hashCode);
    _$hash = $jc(_$hash, amountMinMinor.hashCode);
    _$hash = $jc(_$hash, amountMaxMinor.hashCode);
    _$hash = $jc(_$hash, textTerms.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'InterpretResponseFilter')
          ..add('categoryIds', categoryIds)
          ..add('merchants', merchants)
          ..add('direction', direction)
          ..add('jalaliFrom', jalaliFrom)
          ..add('jalaliTo', jalaliTo)
          ..add('amountMinMinor', amountMinMinor)
          ..add('amountMaxMinor', amountMaxMinor)
          ..add('textTerms', textTerms))
        .toString();
  }
}

class InterpretResponseFilterBuilder
    implements
        Builder<InterpretResponseFilter, InterpretResponseFilterBuilder> {
  _$InterpretResponseFilter? _$v;

  ListBuilder<String>? _categoryIds;
  ListBuilder<String> get categoryIds =>
      _$this._categoryIds ??= ListBuilder<String>();
  set categoryIds(ListBuilder<String>? categoryIds) =>
      _$this._categoryIds = categoryIds;

  ListBuilder<InterpretResponseFilterMerchantsInner>? _merchants;
  ListBuilder<InterpretResponseFilterMerchantsInner> get merchants =>
      _$this._merchants ??=
          ListBuilder<InterpretResponseFilterMerchantsInner>();
  set merchants(
          ListBuilder<InterpretResponseFilterMerchantsInner>? merchants) =>
      _$this._merchants = merchants;

  InterpretResponseFilterDirectionEnum? _direction;
  InterpretResponseFilterDirectionEnum? get direction => _$this._direction;
  set direction(InterpretResponseFilterDirectionEnum? direction) =>
      _$this._direction = direction;

  String? _jalaliFrom;
  String? get jalaliFrom => _$this._jalaliFrom;
  set jalaliFrom(String? jalaliFrom) => _$this._jalaliFrom = jalaliFrom;

  String? _jalaliTo;
  String? get jalaliTo => _$this._jalaliTo;
  set jalaliTo(String? jalaliTo) => _$this._jalaliTo = jalaliTo;

  String? _amountMinMinor;
  String? get amountMinMinor => _$this._amountMinMinor;
  set amountMinMinor(String? amountMinMinor) =>
      _$this._amountMinMinor = amountMinMinor;

  String? _amountMaxMinor;
  String? get amountMaxMinor => _$this._amountMaxMinor;
  set amountMaxMinor(String? amountMaxMinor) =>
      _$this._amountMaxMinor = amountMaxMinor;

  ListBuilder<String>? _textTerms;
  ListBuilder<String> get textTerms =>
      _$this._textTerms ??= ListBuilder<String>();
  set textTerms(ListBuilder<String>? textTerms) =>
      _$this._textTerms = textTerms;

  InterpretResponseFilterBuilder() {
    InterpretResponseFilter._defaults(this);
  }

  InterpretResponseFilterBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _categoryIds = $v.categoryIds?.toBuilder();
      _merchants = $v.merchants?.toBuilder();
      _direction = $v.direction;
      _jalaliFrom = $v.jalaliFrom;
      _jalaliTo = $v.jalaliTo;
      _amountMinMinor = $v.amountMinMinor;
      _amountMaxMinor = $v.amountMaxMinor;
      _textTerms = $v.textTerms?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InterpretResponseFilter other) {
    _$v = other as _$InterpretResponseFilter;
  }

  @override
  void update(void Function(InterpretResponseFilterBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InterpretResponseFilter build() => _build();

  _$InterpretResponseFilter _build() {
    _$InterpretResponseFilter _$result;
    try {
      _$result = _$v ??
          _$InterpretResponseFilter._(
            categoryIds: _categoryIds?.build(),
            merchants: _merchants?.build(),
            direction: direction,
            jalaliFrom: jalaliFrom,
            jalaliTo: jalaliTo,
            amountMinMinor: amountMinMinor,
            amountMaxMinor: amountMaxMinor,
            textTerms: _textTerms?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'categoryIds';
        _categoryIds?.build();
        _$failedField = 'merchants';
        _merchants?.build();

        _$failedField = 'textTerms';
        _textTerms?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'InterpretResponseFilter', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
