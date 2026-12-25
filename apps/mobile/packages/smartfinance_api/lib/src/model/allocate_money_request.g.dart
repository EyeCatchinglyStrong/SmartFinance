// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'allocate_money_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AllocateMoneyRequest extends AllocateMoneyRequest {
  @override
  final Money total;
  @override
  final BuiltList<int> ratios;

  factory _$AllocateMoneyRequest(
          [void Function(AllocateMoneyRequestBuilder)? updates]) =>
      (AllocateMoneyRequestBuilder()..update(updates))._build();

  _$AllocateMoneyRequest._({required this.total, required this.ratios})
      : super._();
  @override
  AllocateMoneyRequest rebuild(
          void Function(AllocateMoneyRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AllocateMoneyRequestBuilder toBuilder() =>
      AllocateMoneyRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AllocateMoneyRequest &&
        total == other.total &&
        ratios == other.ratios;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, total.hashCode);
    _$hash = $jc(_$hash, ratios.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AllocateMoneyRequest')
          ..add('total', total)
          ..add('ratios', ratios))
        .toString();
  }
}

class AllocateMoneyRequestBuilder
    implements Builder<AllocateMoneyRequest, AllocateMoneyRequestBuilder> {
  _$AllocateMoneyRequest? _$v;

  MoneyBuilder? _total;
  MoneyBuilder get total => _$this._total ??= MoneyBuilder();
  set total(MoneyBuilder? total) => _$this._total = total;

  ListBuilder<int>? _ratios;
  ListBuilder<int> get ratios => _$this._ratios ??= ListBuilder<int>();
  set ratios(ListBuilder<int>? ratios) => _$this._ratios = ratios;

  AllocateMoneyRequestBuilder() {
    AllocateMoneyRequest._defaults(this);
  }

  AllocateMoneyRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _total = $v.total.toBuilder();
      _ratios = $v.ratios.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AllocateMoneyRequest other) {
    _$v = other as _$AllocateMoneyRequest;
  }

  @override
  void update(void Function(AllocateMoneyRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AllocateMoneyRequest build() => _build();

  _$AllocateMoneyRequest _build() {
    _$AllocateMoneyRequest _$result;
    try {
      _$result = _$v ??
          _$AllocateMoneyRequest._(
            total: total.build(),
            ratios: ratios.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'total';
        total.build();
        _$failedField = 'ratios';
        ratios.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AllocateMoneyRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
