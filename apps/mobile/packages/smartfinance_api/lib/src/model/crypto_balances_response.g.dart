// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_balances_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CryptoBalancesResponse extends CryptoBalancesResponse {
  @override
  final BuiltList<CryptoBalancesResponseResultsInner> results;

  factory _$CryptoBalancesResponse(
          [void Function(CryptoBalancesResponseBuilder)? updates]) =>
      (CryptoBalancesResponseBuilder()..update(updates))._build();

  _$CryptoBalancesResponse._({required this.results}) : super._();
  @override
  CryptoBalancesResponse rebuild(
          void Function(CryptoBalancesResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoBalancesResponseBuilder toBuilder() =>
      CryptoBalancesResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoBalancesResponse && results == other.results;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, results.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoBalancesResponse')
          ..add('results', results))
        .toString();
  }
}

class CryptoBalancesResponseBuilder
    implements Builder<CryptoBalancesResponse, CryptoBalancesResponseBuilder> {
  _$CryptoBalancesResponse? _$v;

  ListBuilder<CryptoBalancesResponseResultsInner>? _results;
  ListBuilder<CryptoBalancesResponseResultsInner> get results =>
      _$this._results ??= ListBuilder<CryptoBalancesResponseResultsInner>();
  set results(ListBuilder<CryptoBalancesResponseResultsInner>? results) =>
      _$this._results = results;

  CryptoBalancesResponseBuilder() {
    CryptoBalancesResponse._defaults(this);
  }

  CryptoBalancesResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _results = $v.results.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoBalancesResponse other) {
    _$v = other as _$CryptoBalancesResponse;
  }

  @override
  void update(void Function(CryptoBalancesResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoBalancesResponse build() => _build();

  _$CryptoBalancesResponse _build() {
    _$CryptoBalancesResponse _$result;
    try {
      _$result = _$v ??
          _$CryptoBalancesResponse._(
            results: results.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'results';
        results.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CryptoBalancesResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
