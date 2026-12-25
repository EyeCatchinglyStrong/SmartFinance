// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'allocate_money_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AllocateMoneyResponse extends AllocateMoneyResponse {
  @override
  final BuiltList<Money> parts;

  factory _$AllocateMoneyResponse(
          [void Function(AllocateMoneyResponseBuilder)? updates]) =>
      (AllocateMoneyResponseBuilder()..update(updates))._build();

  _$AllocateMoneyResponse._({required this.parts}) : super._();
  @override
  AllocateMoneyResponse rebuild(
          void Function(AllocateMoneyResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AllocateMoneyResponseBuilder toBuilder() =>
      AllocateMoneyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AllocateMoneyResponse && parts == other.parts;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, parts.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AllocateMoneyResponse')
          ..add('parts', parts))
        .toString();
  }
}

class AllocateMoneyResponseBuilder
    implements Builder<AllocateMoneyResponse, AllocateMoneyResponseBuilder> {
  _$AllocateMoneyResponse? _$v;

  ListBuilder<Money>? _parts;
  ListBuilder<Money> get parts => _$this._parts ??= ListBuilder<Money>();
  set parts(ListBuilder<Money>? parts) => _$this._parts = parts;

  AllocateMoneyResponseBuilder() {
    AllocateMoneyResponse._defaults(this);
  }

  AllocateMoneyResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _parts = $v.parts.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AllocateMoneyResponse other) {
    _$v = other as _$AllocateMoneyResponse;
  }

  @override
  void update(void Function(AllocateMoneyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AllocateMoneyResponse build() => _build();

  _$AllocateMoneyResponse _build() {
    _$AllocateMoneyResponse _$result;
    try {
      _$result = _$v ??
          _$AllocateMoneyResponse._(
            parts: parts.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'parts';
        parts.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AllocateMoneyResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
