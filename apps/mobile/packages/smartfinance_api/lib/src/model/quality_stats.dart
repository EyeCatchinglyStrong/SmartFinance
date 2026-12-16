//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/quality_stats_buckets_inner.dart';
import 'package:smartfinance_api/src/model/quality_stats_levels_inner.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'quality_stats.g.dart';

/// QualityStats
///
/// Properties:
/// * [healthy] 
/// * [calibratedAccuracyBp] 
/// * [p95LatencyMs] 
/// * [offlineResolvedBp] 
/// * [llmCostUsdCents] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [llmShareBp] 
/// * [levels] 
/// * [buckets] 
/// * [predictionsTotal] 
/// * [generatedAt] 
@BuiltValue()
abstract class QualityStats implements Built<QualityStats, QualityStatsBuilder> {
  @BuiltValueField(wireName: r'healthy')
  bool get healthy;

  @BuiltValueField(wireName: r'calibrated_accuracy_bp')
  int get calibratedAccuracyBp;

  @BuiltValueField(wireName: r'p95_latency_ms')
  int get p95LatencyMs;

  @BuiltValueField(wireName: r'offline_resolved_bp')
  int get offlineResolvedBp;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'llm_cost_usd_cents')
  String get llmCostUsdCents;

  @BuiltValueField(wireName: r'llm_share_bp')
  int get llmShareBp;

  @BuiltValueField(wireName: r'levels')
  BuiltList<QualityStatsLevelsInner> get levels;

  @BuiltValueField(wireName: r'buckets')
  BuiltList<QualityStatsBucketsInner> get buckets;

  @BuiltValueField(wireName: r'predictions_total')
  int get predictionsTotal;

  @BuiltValueField(wireName: r'generated_at')
  DateTime get generatedAt;

  QualityStats._();

  factory QualityStats([void updates(QualityStatsBuilder b)]) = _$QualityStats;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(QualityStatsBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<QualityStats> get serializer => _$QualityStatsSerializer();
}

class _$QualityStatsSerializer implements PrimitiveSerializer<QualityStats> {
  @override
  final Iterable<Type> types = const [QualityStats, _$QualityStats];

  @override
  final String wireName = r'QualityStats';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    QualityStats object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'healthy';
    yield serializers.serialize(
      object.healthy,
      specifiedType: const FullType(bool),
    );
    yield r'calibrated_accuracy_bp';
    yield serializers.serialize(
      object.calibratedAccuracyBp,
      specifiedType: const FullType(int),
    );
    yield r'p95_latency_ms';
    yield serializers.serialize(
      object.p95LatencyMs,
      specifiedType: const FullType(int),
    );
    yield r'offline_resolved_bp';
    yield serializers.serialize(
      object.offlineResolvedBp,
      specifiedType: const FullType(int),
    );
    yield r'llm_cost_usd_cents';
    yield serializers.serialize(
      object.llmCostUsdCents,
      specifiedType: const FullType(String),
    );
    yield r'llm_share_bp';
    yield serializers.serialize(
      object.llmShareBp,
      specifiedType: const FullType(int),
    );
    yield r'levels';
    yield serializers.serialize(
      object.levels,
      specifiedType: const FullType(BuiltList, [FullType(QualityStatsLevelsInner)]),
    );
    yield r'buckets';
    yield serializers.serialize(
      object.buckets,
      specifiedType: const FullType(BuiltList, [FullType(QualityStatsBucketsInner)]),
    );
    yield r'predictions_total';
    yield serializers.serialize(
      object.predictionsTotal,
      specifiedType: const FullType(int),
    );
    yield r'generated_at';
    yield serializers.serialize(
      object.generatedAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    QualityStats object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required QualityStatsBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'healthy':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.healthy = valueDes;
          break;
        case r'calibrated_accuracy_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.calibratedAccuracyBp = valueDes;
          break;
        case r'p95_latency_ms':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.p95LatencyMs = valueDes;
          break;
        case r'offline_resolved_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.offlineResolvedBp = valueDes;
          break;
        case r'llm_cost_usd_cents':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.llmCostUsdCents = valueDes;
          break;
        case r'llm_share_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.llmShareBp = valueDes;
          break;
        case r'levels':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(QualityStatsLevelsInner)]),
          ) as BuiltList<QualityStatsLevelsInner>;
          result.levels.replace(valueDes);
          break;
        case r'buckets':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(QualityStatsBucketsInner)]),
          ) as BuiltList<QualityStatsBucketsInner>;
          result.buckets.replace(valueDes);
          break;
        case r'predictions_total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.predictionsTotal = valueDes;
          break;
        case r'generated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.generatedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  QualityStats deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = QualityStatsBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}


