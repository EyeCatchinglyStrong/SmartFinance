// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'taxonomy_category.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const TaxonomyCategoryKindEnum _$taxonomyCategoryKindEnum_expense =
    const TaxonomyCategoryKindEnum._('expense');
const TaxonomyCategoryKindEnum _$taxonomyCategoryKindEnum_income =
    const TaxonomyCategoryKindEnum._('income');
const TaxonomyCategoryKindEnum _$taxonomyCategoryKindEnum_transfer =
    const TaxonomyCategoryKindEnum._('transfer');
const TaxonomyCategoryKindEnum _$taxonomyCategoryKindEnum_neutral =
    const TaxonomyCategoryKindEnum._('neutral');

TaxonomyCategoryKindEnum _$taxonomyCategoryKindEnumValueOf(String name) {
  switch (name) {
    case 'expense':
      return _$taxonomyCategoryKindEnum_expense;
    case 'income':
      return _$taxonomyCategoryKindEnum_income;
    case 'transfer':
      return _$taxonomyCategoryKindEnum_transfer;
    case 'neutral':
      return _$taxonomyCategoryKindEnum_neutral;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<TaxonomyCategoryKindEnum> _$taxonomyCategoryKindEnumValues =
    BuiltSet<TaxonomyCategoryKindEnum>(const <TaxonomyCategoryKindEnum>[
  _$taxonomyCategoryKindEnum_expense,
  _$taxonomyCategoryKindEnum_income,
  _$taxonomyCategoryKindEnum_transfer,
  _$taxonomyCategoryKindEnum_neutral,
]);

Serializer<TaxonomyCategoryKindEnum> _$taxonomyCategoryKindEnumSerializer =
    _$TaxonomyCategoryKindEnumSerializer();

class _$TaxonomyCategoryKindEnumSerializer
    implements PrimitiveSerializer<TaxonomyCategoryKindEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'expense': 'expense',
    'income': 'income',
    'transfer': 'transfer',
    'neutral': 'neutral',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'expense': 'expense',
    'income': 'income',
    'transfer': 'transfer',
    'neutral': 'neutral',
  };

  @override
  final Iterable<Type> types = const <Type>[TaxonomyCategoryKindEnum];
  @override
  final String wireName = 'TaxonomyCategoryKindEnum';

  @override
  Object serialize(Serializers serializers, TaxonomyCategoryKindEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  TaxonomyCategoryKindEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      TaxonomyCategoryKindEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$TaxonomyCategory extends TaxonomyCategory {
  @override
  final String id;
  @override
  final String? parentId;
  @override
  final String labelFa;
  @override
  final String labelEn;
  @override
  final String? descriptionFa;
  @override
  final String icon;
  @override
  final String colorToken;
  @override
  final TaxonomyCategoryKindEnum kind;
  @override
  final int sortOrder;

  factory _$TaxonomyCategory(
          [void Function(TaxonomyCategoryBuilder)? updates]) =>
      (TaxonomyCategoryBuilder()..update(updates))._build();

  _$TaxonomyCategory._(
      {required this.id,
      this.parentId,
      required this.labelFa,
      required this.labelEn,
      this.descriptionFa,
      required this.icon,
      required this.colorToken,
      required this.kind,
      required this.sortOrder})
      : super._();
  @override
  TaxonomyCategory rebuild(void Function(TaxonomyCategoryBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TaxonomyCategoryBuilder toBuilder() =>
      TaxonomyCategoryBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TaxonomyCategory &&
        id == other.id &&
        parentId == other.parentId &&
        labelFa == other.labelFa &&
        labelEn == other.labelEn &&
        descriptionFa == other.descriptionFa &&
        icon == other.icon &&
        colorToken == other.colorToken &&
        kind == other.kind &&
        sortOrder == other.sortOrder;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, parentId.hashCode);
    _$hash = $jc(_$hash, labelFa.hashCode);
    _$hash = $jc(_$hash, labelEn.hashCode);
    _$hash = $jc(_$hash, descriptionFa.hashCode);
    _$hash = $jc(_$hash, icon.hashCode);
    _$hash = $jc(_$hash, colorToken.hashCode);
    _$hash = $jc(_$hash, kind.hashCode);
    _$hash = $jc(_$hash, sortOrder.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TaxonomyCategory')
          ..add('id', id)
          ..add('parentId', parentId)
          ..add('labelFa', labelFa)
          ..add('labelEn', labelEn)
          ..add('descriptionFa', descriptionFa)
          ..add('icon', icon)
          ..add('colorToken', colorToken)
          ..add('kind', kind)
          ..add('sortOrder', sortOrder))
        .toString();
  }
}

class TaxonomyCategoryBuilder
    implements Builder<TaxonomyCategory, TaxonomyCategoryBuilder> {
  _$TaxonomyCategory? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _parentId;
  String? get parentId => _$this._parentId;
  set parentId(String? parentId) => _$this._parentId = parentId;

  String? _labelFa;
  String? get labelFa => _$this._labelFa;
  set labelFa(String? labelFa) => _$this._labelFa = labelFa;

  String? _labelEn;
  String? get labelEn => _$this._labelEn;
  set labelEn(String? labelEn) => _$this._labelEn = labelEn;

  String? _descriptionFa;
  String? get descriptionFa => _$this._descriptionFa;
  set descriptionFa(String? descriptionFa) =>
      _$this._descriptionFa = descriptionFa;

  String? _icon;
  String? get icon => _$this._icon;
  set icon(String? icon) => _$this._icon = icon;

  String? _colorToken;
  String? get colorToken => _$this._colorToken;
  set colorToken(String? colorToken) => _$this._colorToken = colorToken;

  TaxonomyCategoryKindEnum? _kind;
  TaxonomyCategoryKindEnum? get kind => _$this._kind;
  set kind(TaxonomyCategoryKindEnum? kind) => _$this._kind = kind;

  int? _sortOrder;
  int? get sortOrder => _$this._sortOrder;
  set sortOrder(int? sortOrder) => _$this._sortOrder = sortOrder;

  TaxonomyCategoryBuilder() {
    TaxonomyCategory._defaults(this);
  }

  TaxonomyCategoryBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _parentId = $v.parentId;
      _labelFa = $v.labelFa;
      _labelEn = $v.labelEn;
      _descriptionFa = $v.descriptionFa;
      _icon = $v.icon;
      _colorToken = $v.colorToken;
      _kind = $v.kind;
      _sortOrder = $v.sortOrder;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TaxonomyCategory other) {
    _$v = other as _$TaxonomyCategory;
  }

  @override
  void update(void Function(TaxonomyCategoryBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TaxonomyCategory build() => _build();

  _$TaxonomyCategory _build() {
    final _$result = _$v ??
        _$TaxonomyCategory._(
          id: BuiltValueNullFieldError.checkNotNull(
              id, r'TaxonomyCategory', 'id'),
          parentId: parentId,
          labelFa: BuiltValueNullFieldError.checkNotNull(
              labelFa, r'TaxonomyCategory', 'labelFa'),
          labelEn: BuiltValueNullFieldError.checkNotNull(
              labelEn, r'TaxonomyCategory', 'labelEn'),
          descriptionFa: descriptionFa,
          icon: BuiltValueNullFieldError.checkNotNull(
              icon, r'TaxonomyCategory', 'icon'),
          colorToken: BuiltValueNullFieldError.checkNotNull(
              colorToken, r'TaxonomyCategory', 'colorToken'),
          kind: BuiltValueNullFieldError.checkNotNull(
              kind, r'TaxonomyCategory', 'kind'),
          sortOrder: BuiltValueNullFieldError.checkNotNull(
              sortOrder, r'TaxonomyCategory', 'sortOrder'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
