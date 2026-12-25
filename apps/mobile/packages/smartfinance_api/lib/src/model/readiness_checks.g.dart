// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'readiness_checks.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ReadinessChecks extends ReadinessChecks {
  @override
  final CheckStatus database;
  @override
  final CheckStatus? ai;
  @override
  final BuiltMap<String, CheckStatus> additionalProperties;

  factory _$ReadinessChecks([void Function(ReadinessChecksBuilder)? updates]) =>
      (ReadinessChecksBuilder()..update(updates))._build();

  _$ReadinessChecks._(
      {required this.database, this.ai, required this.additionalProperties})
      : super._();
  @override
  ReadinessChecks rebuild(void Function(ReadinessChecksBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ReadinessChecksBuilder toBuilder() => ReadinessChecksBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ReadinessChecks &&
        database == other.database &&
        ai == other.ai &&
        additionalProperties == other.additionalProperties;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, database.hashCode);
    _$hash = $jc(_$hash, ai.hashCode);
    _$hash = $jc(_$hash, additionalProperties.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ReadinessChecks')
          ..add('database', database)
          ..add('ai', ai)
          ..add('additionalProperties', additionalProperties))
        .toString();
  }
}

class ReadinessChecksBuilder
    implements Builder<ReadinessChecks, ReadinessChecksBuilder> {
  _$ReadinessChecks? _$v;

  CheckStatus? _database;
  CheckStatus? get database => _$this._database;
  set database(CheckStatus? database) => _$this._database = database;

  CheckStatus? _ai;
  CheckStatus? get ai => _$this._ai;
  set ai(CheckStatus? ai) => _$this._ai = ai;

  MapBuilder<String, CheckStatus>? _additionalProperties;
  MapBuilder<String, CheckStatus> get additionalProperties =>
      _$this._additionalProperties ??= MapBuilder<String, CheckStatus>();
  set additionalProperties(
          MapBuilder<String, CheckStatus>? additionalProperties) =>
      _$this._additionalProperties = additionalProperties;

  ReadinessChecksBuilder() {
    ReadinessChecks._defaults(this);
  }

  ReadinessChecksBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _database = $v.database;
      _ai = $v.ai;
      _additionalProperties = $v.additionalProperties.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ReadinessChecks other) {
    _$v = other as _$ReadinessChecks;
  }

  @override
  void update(void Function(ReadinessChecksBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ReadinessChecks build() => _build();

  _$ReadinessChecks _build() {
    _$ReadinessChecks _$result;
    try {
      _$result = _$v ??
          _$ReadinessChecks._(
            database: BuiltValueNullFieldError.checkNotNull(
                database, r'ReadinessChecks', 'database'),
            ai: ai,
            additionalProperties: additionalProperties.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'additionalProperties';
        additionalProperties.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ReadinessChecks', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
