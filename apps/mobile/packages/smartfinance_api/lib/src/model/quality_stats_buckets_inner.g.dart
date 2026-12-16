// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quality_stats_buckets_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$QualityStatsBucketsInner extends QualityStatsBucketsInner {
  @override
  final int minBp;
  @override
  final int maxBp;
  @override
  final int shareBp;

  factory _$QualityStatsBucketsInner(
          [void Function(QualityStatsBucketsInnerBuilder)? updates]) =>
      (QualityStatsBucketsInnerBuilder()..update(updates))._build();

  _$QualityStatsBucketsInner._(
      {required this.minBp, required this.maxBp, required this.shareBp})
      : super._();
  @override
  QualityStatsBucketsInner rebuild(
          void Function(QualityStatsBucketsInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  QualityStatsBucketsInnerBuilder toBuilder() =>
      QualityStatsBucketsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is QualityStatsBucketsInner &&
        minBp == other.minBp &&
        maxBp == other.maxBp &&
        shareBp == other.shareBp;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, minBp.hashCode);
    _$hash = $jc(_$hash, maxBp.hashCode);
    _$hash = $jc(_$hash, shareBp.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'QualityStatsBucketsInner')
          ..add('minBp', minBp)
          ..add('maxBp', maxBp)
          ..add('shareBp', shareBp))
        .toString();
  }
}

class QualityStatsBucketsInnerBuilder
    implements
        Builder<QualityStatsBucketsInner, QualityStatsBucketsInnerBuilder> {
  _$QualityStatsBucketsInner? _$v;

  int? _minBp;
  int? get minBp => _$this._minBp;
  set minBp(int? minBp) => _$this._minBp = minBp;

  int? _maxBp;
  int? get maxBp => _$this._maxBp;
  set maxBp(int? maxBp) => _$this._maxBp = maxBp;

  int? _shareBp;
  int? get shareBp => _$this._shareBp;
  set shareBp(int? shareBp) => _$this._shareBp = shareBp;

  QualityStatsBucketsInnerBuilder() {
    QualityStatsBucketsInner._defaults(this);
  }

  QualityStatsBucketsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _minBp = $v.minBp;
      _maxBp = $v.maxBp;
      _shareBp = $v.shareBp;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(QualityStatsBucketsInner other) {
    _$v = other as _$QualityStatsBucketsInner;
  }

  @override
  void update(void Function(QualityStatsBucketsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  QualityStatsBucketsInner build() => _build();

  _$QualityStatsBucketsInner _build() {
    final _$result = _$v ??
        _$QualityStatsBucketsInner._(
          minBp: BuiltValueNullFieldError.checkNotNull(
              minBp, r'QualityStatsBucketsInner', 'minBp'),
          maxBp: BuiltValueNullFieldError.checkNotNull(
              maxBp, r'QualityStatsBucketsInner', 'maxBp'),
          shareBp: BuiltValueNullFieldError.checkNotNull(
              shareBp, r'QualityStatsBucketsInner', 'shareBp'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
