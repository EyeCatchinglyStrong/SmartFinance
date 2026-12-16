// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_price.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CryptoPrice extends CryptoPrice {
  @override
  final String symbol;
  @override
  final String usdCents;
  @override
  final String irrMinor;
  @override
  final int change24hBp;

  factory _$CryptoPrice([void Function(CryptoPriceBuilder)? updates]) =>
      (CryptoPriceBuilder()..update(updates))._build();

  _$CryptoPrice._(
      {required this.symbol,
      required this.usdCents,
      required this.irrMinor,
      required this.change24hBp})
      : super._();
  @override
  CryptoPrice rebuild(void Function(CryptoPriceBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoPriceBuilder toBuilder() => CryptoPriceBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoPrice &&
        symbol == other.symbol &&
        usdCents == other.usdCents &&
        irrMinor == other.irrMinor &&
        change24hBp == other.change24hBp;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, symbol.hashCode);
    _$hash = $jc(_$hash, usdCents.hashCode);
    _$hash = $jc(_$hash, irrMinor.hashCode);
    _$hash = $jc(_$hash, change24hBp.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoPrice')
          ..add('symbol', symbol)
          ..add('usdCents', usdCents)
          ..add('irrMinor', irrMinor)
          ..add('change24hBp', change24hBp))
        .toString();
  }
}

class CryptoPriceBuilder implements Builder<CryptoPrice, CryptoPriceBuilder> {
  _$CryptoPrice? _$v;

  String? _symbol;
  String? get symbol => _$this._symbol;
  set symbol(String? symbol) => _$this._symbol = symbol;

  String? _usdCents;
  String? get usdCents => _$this._usdCents;
  set usdCents(String? usdCents) => _$this._usdCents = usdCents;

  String? _irrMinor;
  String? get irrMinor => _$this._irrMinor;
  set irrMinor(String? irrMinor) => _$this._irrMinor = irrMinor;

  int? _change24hBp;
  int? get change24hBp => _$this._change24hBp;
  set change24hBp(int? change24hBp) => _$this._change24hBp = change24hBp;

  CryptoPriceBuilder() {
    CryptoPrice._defaults(this);
  }

  CryptoPriceBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _symbol = $v.symbol;
      _usdCents = $v.usdCents;
      _irrMinor = $v.irrMinor;
      _change24hBp = $v.change24hBp;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoPrice other) {
    _$v = other as _$CryptoPrice;
  }

  @override
  void update(void Function(CryptoPriceBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoPrice build() => _build();

  _$CryptoPrice _build() {
    final _$result = _$v ??
        _$CryptoPrice._(
          symbol: BuiltValueNullFieldError.checkNotNull(
              symbol, r'CryptoPrice', 'symbol'),
          usdCents: BuiltValueNullFieldError.checkNotNull(
              usdCents, r'CryptoPrice', 'usdCents'),
          irrMinor: BuiltValueNullFieldError.checkNotNull(
              irrMinor, r'CryptoPrice', 'irrMinor'),
          change24hBp: BuiltValueNullFieldError.checkNotNull(
              change24hBp, r'CryptoPrice', 'change24hBp'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
