// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parse_stats_batch.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ParseStatsBatch extends ParseStatsBatch {
  @override
  final Date day;
  @override
  final int bundleVersion;
  @override
  final BuiltList<ParseStatsBatchCountsInner> counts;

  factory _$ParseStatsBatch([void Function(ParseStatsBatchBuilder)? updates]) =>
      (ParseStatsBatchBuilder()..update(updates))._build();

  _$ParseStatsBatch._(
      {required this.day, required this.bundleVersion, required this.counts})
      : super._();
  @override
  ParseStatsBatch rebuild(void Function(ParseStatsBatchBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ParseStatsBatchBuilder toBuilder() => ParseStatsBatchBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ParseStatsBatch &&
        day == other.day &&
        bundleVersion == other.bundleVersion &&
        counts == other.counts;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, day.hashCode);
    _$hash = $jc(_$hash, bundleVersion.hashCode);
    _$hash = $jc(_$hash, counts.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ParseStatsBatch')
          ..add('day', day)
          ..add('bundleVersion', bundleVersion)
          ..add('counts', counts))
        .toString();
  }
}

class ParseStatsBatchBuilder
    implements Builder<ParseStatsBatch, ParseStatsBatchBuilder> {
  _$ParseStatsBatch? _$v;

  Date? _day;
  Date? get day => _$this._day;
  set day(Date? day) => _$this._day = day;

  int? _bundleVersion;
  int? get bundleVersion => _$this._bundleVersion;
  set bundleVersion(int? bundleVersion) =>
      _$this._bundleVersion = bundleVersion;

  ListBuilder<ParseStatsBatchCountsInner>? _counts;
  ListBuilder<ParseStatsBatchCountsInner> get counts =>
      _$this._counts ??= ListBuilder<ParseStatsBatchCountsInner>();
  set counts(ListBuilder<ParseStatsBatchCountsInner>? counts) =>
      _$this._counts = counts;

  ParseStatsBatchBuilder() {
    ParseStatsBatch._defaults(this);
  }

  ParseStatsBatchBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _day = $v.day;
      _bundleVersion = $v.bundleVersion;
      _counts = $v.counts.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ParseStatsBatch other) {
    _$v = other as _$ParseStatsBatch;
  }

  @override
  void update(void Function(ParseStatsBatchBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ParseStatsBatch build() => _build();

  _$ParseStatsBatch _build() {
    _$ParseStatsBatch _$result;
    try {
      _$result = _$v ??
          _$ParseStatsBatch._(
            day: BuiltValueNullFieldError.checkNotNull(
                day, r'ParseStatsBatch', 'day'),
            bundleVersion: BuiltValueNullFieldError.checkNotNull(
                bundleVersion, r'ParseStatsBatch', 'bundleVersion'),
            counts: counts.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'counts';
        counts.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ParseStatsBatch', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
