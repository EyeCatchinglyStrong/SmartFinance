// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'draft_test_result.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DraftTestResult extends DraftTestResult {
  @override
  final bool passed;
  @override
  final bool re2Safe;
  @override
  final BuiltList<String>? errors;
  @override
  final BuiltList<FixtureResult> fixtures;
  @override
  final int samplesMatched;
  @override
  final int samplesTotal;

  factory _$DraftTestResult([void Function(DraftTestResultBuilder)? updates]) =>
      (DraftTestResultBuilder()..update(updates))._build();

  _$DraftTestResult._(
      {required this.passed,
      required this.re2Safe,
      this.errors,
      required this.fixtures,
      required this.samplesMatched,
      required this.samplesTotal})
      : super._();
  @override
  DraftTestResult rebuild(void Function(DraftTestResultBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DraftTestResultBuilder toBuilder() => DraftTestResultBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DraftTestResult &&
        passed == other.passed &&
        re2Safe == other.re2Safe &&
        errors == other.errors &&
        fixtures == other.fixtures &&
        samplesMatched == other.samplesMatched &&
        samplesTotal == other.samplesTotal;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, passed.hashCode);
    _$hash = $jc(_$hash, re2Safe.hashCode);
    _$hash = $jc(_$hash, errors.hashCode);
    _$hash = $jc(_$hash, fixtures.hashCode);
    _$hash = $jc(_$hash, samplesMatched.hashCode);
    _$hash = $jc(_$hash, samplesTotal.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DraftTestResult')
          ..add('passed', passed)
          ..add('re2Safe', re2Safe)
          ..add('errors', errors)
          ..add('fixtures', fixtures)
          ..add('samplesMatched', samplesMatched)
          ..add('samplesTotal', samplesTotal))
        .toString();
  }
}

class DraftTestResultBuilder
    implements Builder<DraftTestResult, DraftTestResultBuilder> {
  _$DraftTestResult? _$v;

  bool? _passed;
  bool? get passed => _$this._passed;
  set passed(bool? passed) => _$this._passed = passed;

  bool? _re2Safe;
  bool? get re2Safe => _$this._re2Safe;
  set re2Safe(bool? re2Safe) => _$this._re2Safe = re2Safe;

  ListBuilder<String>? _errors;
  ListBuilder<String> get errors => _$this._errors ??= ListBuilder<String>();
  set errors(ListBuilder<String>? errors) => _$this._errors = errors;

  ListBuilder<FixtureResult>? _fixtures;
  ListBuilder<FixtureResult> get fixtures =>
      _$this._fixtures ??= ListBuilder<FixtureResult>();
  set fixtures(ListBuilder<FixtureResult>? fixtures) =>
      _$this._fixtures = fixtures;

  int? _samplesMatched;
  int? get samplesMatched => _$this._samplesMatched;
  set samplesMatched(int? samplesMatched) =>
      _$this._samplesMatched = samplesMatched;

  int? _samplesTotal;
  int? get samplesTotal => _$this._samplesTotal;
  set samplesTotal(int? samplesTotal) => _$this._samplesTotal = samplesTotal;

  DraftTestResultBuilder() {
    DraftTestResult._defaults(this);
  }

  DraftTestResultBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _passed = $v.passed;
      _re2Safe = $v.re2Safe;
      _errors = $v.errors?.toBuilder();
      _fixtures = $v.fixtures.toBuilder();
      _samplesMatched = $v.samplesMatched;
      _samplesTotal = $v.samplesTotal;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DraftTestResult other) {
    _$v = other as _$DraftTestResult;
  }

  @override
  void update(void Function(DraftTestResultBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DraftTestResult build() => _build();

  _$DraftTestResult _build() {
    _$DraftTestResult _$result;
    try {
      _$result = _$v ??
          _$DraftTestResult._(
            passed: BuiltValueNullFieldError.checkNotNull(
                passed, r'DraftTestResult', 'passed'),
            re2Safe: BuiltValueNullFieldError.checkNotNull(
                re2Safe, r'DraftTestResult', 're2Safe'),
            errors: _errors?.build(),
            fixtures: fixtures.build(),
            samplesMatched: BuiltValueNullFieldError.checkNotNull(
                samplesMatched, r'DraftTestResult', 'samplesMatched'),
            samplesTotal: BuiltValueNullFieldError.checkNotNull(
                samplesTotal, r'DraftTestResult', 'samplesTotal'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'errors';
        _errors?.build();
        _$failedField = 'fixtures';
        fixtures.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'DraftTestResult', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
