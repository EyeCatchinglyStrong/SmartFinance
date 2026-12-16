// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_prices_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CryptoPricesResponse extends CryptoPricesResponse {
  @override
  final String usdtIrrMinor;
  @override
  final bool isStale;
  @override
  final DateTime pricedAt;
  @override
  final BuiltList<CryptoPrice> prices;

  factory _$CryptoPricesResponse(
          [void Function(CryptoPricesResponseBuilder)? updates]) =>
      (CryptoPricesResponseBuilder()..update(updates))._build();

  _$CryptoPricesResponse._(
      {required this.usdtIrrMinor,
      required this.isStale,
      required this.pricedAt,
      required this.prices})
      : super._();
  @override
  CryptoPricesResponse rebuild(
          void Function(CryptoPricesResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoPricesResponseBuilder toBuilder() =>
      CryptoPricesResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoPricesResponse &&
        usdtIrrMinor == other.usdtIrrMinor &&
        isStale == other.isStale &&
        pricedAt == other.pricedAt &&
        prices == other.prices;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, usdtIrrMinor.hashCode);
    _$hash = $jc(_$hash, isStale.hashCode);
    _$hash = $jc(_$hash, pricedAt.hashCode);
    _$hash = $jc(_$hash, prices.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoPricesResponse')
          ..add('usdtIrrMinor', usdtIrrMinor)
          ..add('isStale', isStale)
          ..add('pricedAt', pricedAt)
          ..add('prices', prices))
        .toString();
  }
}

class CryptoPricesResponseBuilder
    implements Builder<CryptoPricesResponse, CryptoPricesResponseBuilder> {
  _$CryptoPricesResponse? _$v;

  String? _usdtIrrMinor;
  String? get usdtIrrMinor => _$this._usdtIrrMinor;
  set usdtIrrMinor(String? usdtIrrMinor) => _$this._usdtIrrMinor = usdtIrrMinor;

  bool? _isStale;
  bool? get isStale => _$this._isStale;
  set isStale(bool? isStale) => _$this._isStale = isStale;

  DateTime? _pricedAt;
  DateTime? get pricedAt => _$this._pricedAt;
  set pricedAt(DateTime? pricedAt) => _$this._pricedAt = pricedAt;

  ListBuilder<CryptoPrice>? _prices;
  ListBuilder<CryptoPrice> get prices =>
      _$this._prices ??= ListBuilder<CryptoPrice>();
  set prices(ListBuilder<CryptoPrice>? prices) => _$this._prices = prices;

  CryptoPricesResponseBuilder() {
    CryptoPricesResponse._defaults(this);
  }

  CryptoPricesResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _usdtIrrMinor = $v.usdtIrrMinor;
      _isStale = $v.isStale;
      _pricedAt = $v.pricedAt;
      _prices = $v.prices.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoPricesResponse other) {
    _$v = other as _$CryptoPricesResponse;
  }

  @override
  void update(void Function(CryptoPricesResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoPricesResponse build() => _build();

  _$CryptoPricesResponse _build() {
    _$CryptoPricesResponse _$result;
    try {
      _$result = _$v ??
          _$CryptoPricesResponse._(
            usdtIrrMinor: BuiltValueNullFieldError.checkNotNull(
                usdtIrrMinor, r'CryptoPricesResponse', 'usdtIrrMinor'),
            isStale: BuiltValueNullFieldError.checkNotNull(
                isStale, r'CryptoPricesResponse', 'isStale'),
            pricedAt: BuiltValueNullFieldError.checkNotNull(
                pricedAt, r'CryptoPricesResponse', 'pricedAt'),
            prices: prices.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'prices';
        prices.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CryptoPricesResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
