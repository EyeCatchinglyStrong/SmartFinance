// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parse_stats_batch_counts_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ParseStatsBatchCountsInner extends ParseStatsBatchCountsInner {
  @override
  final String templateId;
  @override
  final int matched;
  @override
  final int fallback;

  factory _$ParseStatsBatchCountsInner(
          [void Function(ParseStatsBatchCountsInnerBuilder)? updates]) =>
      (ParseStatsBatchCountsInnerBuilder()..update(updates))._build();

  _$ParseStatsBatchCountsInner._(
      {required this.templateId, required this.matched, required this.fallback})
      : super._();
  @override
  ParseStatsBatchCountsInner rebuild(
          void Function(ParseStatsBatchCountsInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ParseStatsBatchCountsInnerBuilder toBuilder() =>
      ParseStatsBatchCountsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ParseStatsBatchCountsInner &&
        templateId == other.templateId &&
        matched == other.matched &&
        fallback == other.fallback;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, templateId.hashCode);
    _$hash = $jc(_$hash, matched.hashCode);
    _$hash = $jc(_$hash, fallback.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ParseStatsBatchCountsInner')
          ..add('templateId', templateId)
          ..add('matched', matched)
          ..add('fallback', fallback))
        .toString();
  }
}

class ParseStatsBatchCountsInnerBuilder
    implements
        Builder<ParseStatsBatchCountsInner, ParseStatsBatchCountsInnerBuilder> {
  _$ParseStatsBatchCountsInner? _$v;

  String? _templateId;
  String? get templateId => _$this._templateId;
  set templateId(String? templateId) => _$this._templateId = templateId;

  int? _matched;
  int? get matched => _$this._matched;
  set matched(int? matched) => _$this._matched = matched;

  int? _fallback;
  int? get fallback => _$this._fallback;
  set fallback(int? fallback) => _$this._fallback = fallback;

  ParseStatsBatchCountsInnerBuilder() {
    ParseStatsBatchCountsInner._defaults(this);
  }

  ParseStatsBatchCountsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _templateId = $v.templateId;
      _matched = $v.matched;
      _fallback = $v.fallback;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ParseStatsBatchCountsInner other) {
    _$v = other as _$ParseStatsBatchCountsInner;
  }

  @override
  void update(void Function(ParseStatsBatchCountsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ParseStatsBatchCountsInner build() => _build();

  _$ParseStatsBatchCountsInner _build() {
    final _$result = _$v ??
        _$ParseStatsBatchCountsInner._(
          templateId: BuiltValueNullFieldError.checkNotNull(
              templateId, r'ParseStatsBatchCountsInner', 'templateId'),
          matched: BuiltValueNullFieldError.checkNotNull(
              matched, r'ParseStatsBatchCountsInner', 'matched'),
          fallback: BuiltValueNullFieldError.checkNotNull(
              fallback, r'ParseStatsBatchCountsInner', 'fallback'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
