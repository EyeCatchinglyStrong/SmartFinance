// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quality_stats.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$QualityStats extends QualityStats {
  @override
  final bool healthy;
  @override
  final int calibratedAccuracyBp;
  @override
  final int p95LatencyMs;
  @override
  final int offlineResolvedBp;
  @override
  final String llmCostUsdCents;
  @override
  final int llmShareBp;
  @override
  final BuiltList<QualityStatsLevelsInner> levels;
  @override
  final BuiltList<QualityStatsBucketsInner> buckets;
  @override
  final int predictionsTotal;
  @override
  final DateTime generatedAt;

  factory _$QualityStats([void Function(QualityStatsBuilder)? updates]) =>
      (QualityStatsBuilder()..update(updates))._build();

  _$QualityStats._(
      {required this.healthy,
      required this.calibratedAccuracyBp,
      required this.p95LatencyMs,
      required this.offlineResolvedBp,
      required this.llmCostUsdCents,
      required this.llmShareBp,
      required this.levels,
      required this.buckets,
      required this.predictionsTotal,
      required this.generatedAt})
      : super._();
  @override
  QualityStats rebuild(void Function(QualityStatsBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  QualityStatsBuilder toBuilder() => QualityStatsBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is QualityStats &&
        healthy == other.healthy &&
        calibratedAccuracyBp == other.calibratedAccuracyBp &&
        p95LatencyMs == other.p95LatencyMs &&
        offlineResolvedBp == other.offlineResolvedBp &&
        llmCostUsdCents == other.llmCostUsdCents &&
        llmShareBp == other.llmShareBp &&
        levels == other.levels &&
        buckets == other.buckets &&
        predictionsTotal == other.predictionsTotal &&
        generatedAt == other.generatedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, healthy.hashCode);
    _$hash = $jc(_$hash, calibratedAccuracyBp.hashCode);
    _$hash = $jc(_$hash, p95LatencyMs.hashCode);
    _$hash = $jc(_$hash, offlineResolvedBp.hashCode);
    _$hash = $jc(_$hash, llmCostUsdCents.hashCode);
    _$hash = $jc(_$hash, llmShareBp.hashCode);
    _$hash = $jc(_$hash, levels.hashCode);
    _$hash = $jc(_$hash, buckets.hashCode);
    _$hash = $jc(_$hash, predictionsTotal.hashCode);
    _$hash = $jc(_$hash, generatedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'QualityStats')
          ..add('healthy', healthy)
          ..add('calibratedAccuracyBp', calibratedAccuracyBp)
          ..add('p95LatencyMs', p95LatencyMs)
          ..add('offlineResolvedBp', offlineResolvedBp)
          ..add('llmCostUsdCents', llmCostUsdCents)
          ..add('llmShareBp', llmShareBp)
          ..add('levels', levels)
          ..add('buckets', buckets)
          ..add('predictionsTotal', predictionsTotal)
          ..add('generatedAt', generatedAt))
        .toString();
  }
}

class QualityStatsBuilder
    implements Builder<QualityStats, QualityStatsBuilder> {
  _$QualityStats? _$v;

  bool? _healthy;
  bool? get healthy => _$this._healthy;
  set healthy(bool? healthy) => _$this._healthy = healthy;

  int? _calibratedAccuracyBp;
  int? get calibratedAccuracyBp => _$this._calibratedAccuracyBp;
  set calibratedAccuracyBp(int? calibratedAccuracyBp) =>
      _$this._calibratedAccuracyBp = calibratedAccuracyBp;

  int? _p95LatencyMs;
  int? get p95LatencyMs => _$this._p95LatencyMs;
  set p95LatencyMs(int? p95LatencyMs) => _$this._p95LatencyMs = p95LatencyMs;

  int? _offlineResolvedBp;
  int? get offlineResolvedBp => _$this._offlineResolvedBp;
  set offlineResolvedBp(int? offlineResolvedBp) =>
      _$this._offlineResolvedBp = offlineResolvedBp;

  String? _llmCostUsdCents;
  String? get llmCostUsdCents => _$this._llmCostUsdCents;
  set llmCostUsdCents(String? llmCostUsdCents) =>
      _$this._llmCostUsdCents = llmCostUsdCents;

  int? _llmShareBp;
  int? get llmShareBp => _$this._llmShareBp;
  set llmShareBp(int? llmShareBp) => _$this._llmShareBp = llmShareBp;

  ListBuilder<QualityStatsLevelsInner>? _levels;
  ListBuilder<QualityStatsLevelsInner> get levels =>
      _$this._levels ??= ListBuilder<QualityStatsLevelsInner>();
  set levels(ListBuilder<QualityStatsLevelsInner>? levels) =>
      _$this._levels = levels;

  ListBuilder<QualityStatsBucketsInner>? _buckets;
  ListBuilder<QualityStatsBucketsInner> get buckets =>
      _$this._buckets ??= ListBuilder<QualityStatsBucketsInner>();
  set buckets(ListBuilder<QualityStatsBucketsInner>? buckets) =>
      _$this._buckets = buckets;

  int? _predictionsTotal;
  int? get predictionsTotal => _$this._predictionsTotal;
  set predictionsTotal(int? predictionsTotal) =>
      _$this._predictionsTotal = predictionsTotal;

  DateTime? _generatedAt;
  DateTime? get generatedAt => _$this._generatedAt;
  set generatedAt(DateTime? generatedAt) => _$this._generatedAt = generatedAt;

  QualityStatsBuilder() {
    QualityStats._defaults(this);
  }

  QualityStatsBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _healthy = $v.healthy;
      _calibratedAccuracyBp = $v.calibratedAccuracyBp;
      _p95LatencyMs = $v.p95LatencyMs;
      _offlineResolvedBp = $v.offlineResolvedBp;
      _llmCostUsdCents = $v.llmCostUsdCents;
      _llmShareBp = $v.llmShareBp;
      _levels = $v.levels.toBuilder();
      _buckets = $v.buckets.toBuilder();
      _predictionsTotal = $v.predictionsTotal;
      _generatedAt = $v.generatedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(QualityStats other) {
    _$v = other as _$QualityStats;
  }

  @override
  void update(void Function(QualityStatsBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  QualityStats build() => _build();

  _$QualityStats _build() {
    _$QualityStats _$result;
    try {
      _$result = _$v ??
          _$QualityStats._(
            healthy: BuiltValueNullFieldError.checkNotNull(
                healthy, r'QualityStats', 'healthy'),
            calibratedAccuracyBp: BuiltValueNullFieldError.checkNotNull(
                calibratedAccuracyBp, r'QualityStats', 'calibratedAccuracyBp'),
            p95LatencyMs: BuiltValueNullFieldError.checkNotNull(
                p95LatencyMs, r'QualityStats', 'p95LatencyMs'),
            offlineResolvedBp: BuiltValueNullFieldError.checkNotNull(
                offlineResolvedBp, r'QualityStats', 'offlineResolvedBp'),
            llmCostUsdCents: BuiltValueNullFieldError.checkNotNull(
                llmCostUsdCents, r'QualityStats', 'llmCostUsdCents'),
            llmShareBp: BuiltValueNullFieldError.checkNotNull(
                llmShareBp, r'QualityStats', 'llmShareBp'),
            levels: levels.build(),
            buckets: buckets.build(),
            predictionsTotal: BuiltValueNullFieldError.checkNotNull(
                predictionsTotal, r'QualityStats', 'predictionsTotal'),
            generatedAt: BuiltValueNullFieldError.checkNotNull(
                generatedAt, r'QualityStats', 'generatedAt'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'levels';
        levels.build();
        _$failedField = 'buckets';
        buckets.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'QualityStats', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
