// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_balances_response_results_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CryptoBalancesResponseResultsInnerStatusEnum
    _$cryptoBalancesResponseResultsInnerStatusEnum_ok =
    const CryptoBalancesResponseResultsInnerStatusEnum._('ok');
const CryptoBalancesResponseResultsInnerStatusEnum
    _$cryptoBalancesResponseResultsInnerStatusEnum_invalidAddress =
    const CryptoBalancesResponseResultsInnerStatusEnum._('invalidAddress');
const CryptoBalancesResponseResultsInnerStatusEnum
    _$cryptoBalancesResponseResultsInnerStatusEnum_unavailable =
    const CryptoBalancesResponseResultsInnerStatusEnum._('unavailable');

CryptoBalancesResponseResultsInnerStatusEnum
    _$cryptoBalancesResponseResultsInnerStatusEnumValueOf(String name) {
  switch (name) {
    case 'ok':
      return _$cryptoBalancesResponseResultsInnerStatusEnum_ok;
    case 'invalidAddress':
      return _$cryptoBalancesResponseResultsInnerStatusEnum_invalidAddress;
    case 'unavailable':
      return _$cryptoBalancesResponseResultsInnerStatusEnum_unavailable;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CryptoBalancesResponseResultsInnerStatusEnum>
    _$cryptoBalancesResponseResultsInnerStatusEnumValues = BuiltSet<
        CryptoBalancesResponseResultsInnerStatusEnum>(const <CryptoBalancesResponseResultsInnerStatusEnum>[
  _$cryptoBalancesResponseResultsInnerStatusEnum_ok,
  _$cryptoBalancesResponseResultsInnerStatusEnum_invalidAddress,
  _$cryptoBalancesResponseResultsInnerStatusEnum_unavailable,
]);

Serializer<CryptoBalancesResponseResultsInnerStatusEnum>
    _$cryptoBalancesResponseResultsInnerStatusEnumSerializer =
    _$CryptoBalancesResponseResultsInnerStatusEnumSerializer();

class _$CryptoBalancesResponseResultsInnerStatusEnumSerializer
    implements
        PrimitiveSerializer<CryptoBalancesResponseResultsInnerStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'ok': 'ok',
    'invalidAddress': 'invalid_address',
    'unavailable': 'unavailable',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'ok': 'ok',
    'invalid_address': 'invalidAddress',
    'unavailable': 'unavailable',
  };

  @override
  final Iterable<Type> types = const <Type>[
    CryptoBalancesResponseResultsInnerStatusEnum
  ];
  @override
  final String wireName = 'CryptoBalancesResponseResultsInnerStatusEnum';

  @override
  Object serialize(Serializers serializers,
          CryptoBalancesResponseResultsInnerStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CryptoBalancesResponseResultsInnerStatusEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CryptoBalancesResponseResultsInnerStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CryptoBalancesResponseResultsInner
    extends CryptoBalancesResponseResultsInner {
  @override
  final int index;
  @override
  final CryptoBalancesResponseResultsInnerStatusEnum status;
  @override
  final bool isStale;
  @override
  final DateTime? fetchedAt;
  @override
  final BuiltList<CryptoAsset> assets;

  factory _$CryptoBalancesResponseResultsInner(
          [void Function(CryptoBalancesResponseResultsInnerBuilder)?
              updates]) =>
      (CryptoBalancesResponseResultsInnerBuilder()..update(updates))._build();

  _$CryptoBalancesResponseResultsInner._(
      {required this.index,
      required this.status,
      required this.isStale,
      this.fetchedAt,
      required this.assets})
      : super._();
  @override
  CryptoBalancesResponseResultsInner rebuild(
          void Function(CryptoBalancesResponseResultsInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoBalancesResponseResultsInnerBuilder toBuilder() =>
      CryptoBalancesResponseResultsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoBalancesResponseResultsInner &&
        index == other.index &&
        status == other.status &&
        isStale == other.isStale &&
        fetchedAt == other.fetchedAt &&
        assets == other.assets;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, index.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, isStale.hashCode);
    _$hash = $jc(_$hash, fetchedAt.hashCode);
    _$hash = $jc(_$hash, assets.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoBalancesResponseResultsInner')
          ..add('index', index)
          ..add('status', status)
          ..add('isStale', isStale)
          ..add('fetchedAt', fetchedAt)
          ..add('assets', assets))
        .toString();
  }
}

class CryptoBalancesResponseResultsInnerBuilder
    implements
        Builder<CryptoBalancesResponseResultsInner,
            CryptoBalancesResponseResultsInnerBuilder> {
  _$CryptoBalancesResponseResultsInner? _$v;

  int? _index;
  int? get index => _$this._index;
  set index(int? index) => _$this._index = index;

  CryptoBalancesResponseResultsInnerStatusEnum? _status;
  CryptoBalancesResponseResultsInnerStatusEnum? get status => _$this._status;
  set status(CryptoBalancesResponseResultsInnerStatusEnum? status) =>
      _$this._status = status;

  bool? _isStale;
  bool? get isStale => _$this._isStale;
  set isStale(bool? isStale) => _$this._isStale = isStale;

  DateTime? _fetchedAt;
  DateTime? get fetchedAt => _$this._fetchedAt;
  set fetchedAt(DateTime? fetchedAt) => _$this._fetchedAt = fetchedAt;

  ListBuilder<CryptoAsset>? _assets;
  ListBuilder<CryptoAsset> get assets =>
      _$this._assets ??= ListBuilder<CryptoAsset>();
  set assets(ListBuilder<CryptoAsset>? assets) => _$this._assets = assets;

  CryptoBalancesResponseResultsInnerBuilder() {
    CryptoBalancesResponseResultsInner._defaults(this);
  }

  CryptoBalancesResponseResultsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _index = $v.index;
      _status = $v.status;
      _isStale = $v.isStale;
      _fetchedAt = $v.fetchedAt;
      _assets = $v.assets.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoBalancesResponseResultsInner other) {
    _$v = other as _$CryptoBalancesResponseResultsInner;
  }

  @override
  void update(
      void Function(CryptoBalancesResponseResultsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoBalancesResponseResultsInner build() => _build();

  _$CryptoBalancesResponseResultsInner _build() {
    _$CryptoBalancesResponseResultsInner _$result;
    try {
      _$result = _$v ??
          _$CryptoBalancesResponseResultsInner._(
            index: BuiltValueNullFieldError.checkNotNull(
                index, r'CryptoBalancesResponseResultsInner', 'index'),
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'CryptoBalancesResponseResultsInner', 'status'),
            isStale: BuiltValueNullFieldError.checkNotNull(
                isStale, r'CryptoBalancesResponseResultsInner', 'isStale'),
            fetchedAt: fetchedAt,
            assets: assets.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'assets';
        assets.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CryptoBalancesResponseResultsInner', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
