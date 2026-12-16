// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_balances_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CryptoBalancesRequest extends CryptoBalancesRequest {
  @override
  final BuiltList<CryptoWalletRef> wallets;

  factory _$CryptoBalancesRequest(
          [void Function(CryptoBalancesRequestBuilder)? updates]) =>
      (CryptoBalancesRequestBuilder()..update(updates))._build();

  _$CryptoBalancesRequest._({required this.wallets}) : super._();
  @override
  CryptoBalancesRequest rebuild(
          void Function(CryptoBalancesRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoBalancesRequestBuilder toBuilder() =>
      CryptoBalancesRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoBalancesRequest && wallets == other.wallets;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, wallets.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoBalancesRequest')
          ..add('wallets', wallets))
        .toString();
  }
}

class CryptoBalancesRequestBuilder
    implements Builder<CryptoBalancesRequest, CryptoBalancesRequestBuilder> {
  _$CryptoBalancesRequest? _$v;

  ListBuilder<CryptoWalletRef>? _wallets;
  ListBuilder<CryptoWalletRef> get wallets =>
      _$this._wallets ??= ListBuilder<CryptoWalletRef>();
  set wallets(ListBuilder<CryptoWalletRef>? wallets) =>
      _$this._wallets = wallets;

  CryptoBalancesRequestBuilder() {
    CryptoBalancesRequest._defaults(this);
  }

  CryptoBalancesRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _wallets = $v.wallets.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoBalancesRequest other) {
    _$v = other as _$CryptoBalancesRequest;
  }

  @override
  void update(void Function(CryptoBalancesRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoBalancesRequest build() => _build();

  _$CryptoBalancesRequest _build() {
    _$CryptoBalancesRequest _$result;
    try {
      _$result = _$v ??
          _$CryptoBalancesRequest._(
            wallets: wallets.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'wallets';
        wallets.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CryptoBalancesRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
