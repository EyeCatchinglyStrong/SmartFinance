// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fixture_result.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$FixtureResult extends FixtureResult {
  @override
  final String fixtureId;
  @override
  final bool passed;
  @override
  final String? diff;

  factory _$FixtureResult([void Function(FixtureResultBuilder)? updates]) =>
      (FixtureResultBuilder()..update(updates))._build();

  _$FixtureResult._({required this.fixtureId, required this.passed, this.diff})
      : super._();
  @override
  FixtureResult rebuild(void Function(FixtureResultBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  FixtureResultBuilder toBuilder() => FixtureResultBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is FixtureResult &&
        fixtureId == other.fixtureId &&
        passed == other.passed &&
        diff == other.diff;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, fixtureId.hashCode);
    _$hash = $jc(_$hash, passed.hashCode);
    _$hash = $jc(_$hash, diff.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'FixtureResult')
          ..add('fixtureId', fixtureId)
          ..add('passed', passed)
          ..add('diff', diff))
        .toString();
  }
}

class FixtureResultBuilder
    implements Builder<FixtureResult, FixtureResultBuilder> {
  _$FixtureResult? _$v;

  String? _fixtureId;
  String? get fixtureId => _$this._fixtureId;
  set fixtureId(String? fixtureId) => _$this._fixtureId = fixtureId;

  bool? _passed;
  bool? get passed => _$this._passed;
  set passed(bool? passed) => _$this._passed = passed;

  String? _diff;
  String? get diff => _$this._diff;
  set diff(String? diff) => _$this._diff = diff;

  FixtureResultBuilder() {
    FixtureResult._defaults(this);
  }

  FixtureResultBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fixtureId = $v.fixtureId;
      _passed = $v.passed;
      _diff = $v.diff;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(FixtureResult other) {
    _$v = other as _$FixtureResult;
  }

  @override
  void update(void Function(FixtureResultBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  FixtureResult build() => _build();

  _$FixtureResult _build() {
    final _$result = _$v ??
        _$FixtureResult._(
          fixtureId: BuiltValueNullFieldError.checkNotNull(
              fixtureId, r'FixtureResult', 'fixtureId'),
          passed: BuiltValueNullFieldError.checkNotNull(
              passed, r'FixtureResult', 'passed'),
          diff: diff,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
