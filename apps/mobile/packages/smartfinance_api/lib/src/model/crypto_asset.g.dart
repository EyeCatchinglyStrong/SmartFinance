// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_asset.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CryptoAsset extends CryptoAsset {
  @override
  final String symbol;
  @override
  final String? contractAddress;
  @override
  final String balanceRaw;
  @override
  final int decimals;

  factory _$CryptoAsset([void Function(CryptoAssetBuilder)? updates]) =>
      (CryptoAssetBuilder()..update(updates))._build();

  _$CryptoAsset._(
      {required this.symbol,
      this.contractAddress,
      required this.balanceRaw,
      required this.decimals})
      : super._();
  @override
  CryptoAsset rebuild(void Function(CryptoAssetBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoAssetBuilder toBuilder() => CryptoAssetBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoAsset &&
        symbol == other.symbol &&
        contractAddress == other.contractAddress &&
        balanceRaw == other.balanceRaw &&
        decimals == other.decimals;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, symbol.hashCode);
    _$hash = $jc(_$hash, contractAddress.hashCode);
    _$hash = $jc(_$hash, balanceRaw.hashCode);
    _$hash = $jc(_$hash, decimals.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoAsset')
          ..add('symbol', symbol)
          ..add('contractAddress', contractAddress)
          ..add('balanceRaw', balanceRaw)
          ..add('decimals', decimals))
        .toString();
  }
}

class CryptoAssetBuilder implements Builder<CryptoAsset, CryptoAssetBuilder> {
  _$CryptoAsset? _$v;

  String? _symbol;
  String? get symbol => _$this._symbol;
  set symbol(String? symbol) => _$this._symbol = symbol;

  String? _contractAddress;
  String? get contractAddress => _$this._contractAddress;
  set contractAddress(String? contractAddress) =>
      _$this._contractAddress = contractAddress;

  String? _balanceRaw;
  String? get balanceRaw => _$this._balanceRaw;
  set balanceRaw(String? balanceRaw) => _$this._balanceRaw = balanceRaw;

  int? _decimals;
  int? get decimals => _$this._decimals;
  set decimals(int? decimals) => _$this._decimals = decimals;

  CryptoAssetBuilder() {
    CryptoAsset._defaults(this);
  }

  CryptoAssetBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _symbol = $v.symbol;
      _contractAddress = $v.contractAddress;
      _balanceRaw = $v.balanceRaw;
      _decimals = $v.decimals;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoAsset other) {
    _$v = other as _$CryptoAsset;
  }

  @override
  void update(void Function(CryptoAssetBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoAsset build() => _build();

  _$CryptoAsset _build() {
    final _$result = _$v ??
        _$CryptoAsset._(
          symbol: BuiltValueNullFieldError.checkNotNull(
              symbol, r'CryptoAsset', 'symbol'),
          contractAddress: contractAddress,
          balanceRaw: BuiltValueNullFieldError.checkNotNull(
              balanceRaw, r'CryptoAsset', 'balanceRaw'),
          decimals: BuiltValueNullFieldError.checkNotNull(
              decimals, r'CryptoAsset', 'decimals'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
