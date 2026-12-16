//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'quality_stats_levels_inner.g.dart';

/// QualityStatsLevelsInner
///
/// Properties:
/// * [level] 
/// * [shareBp] 
@BuiltValue()
abstract class QualityStatsLevelsInner implements Built<QualityStatsLevelsInner, QualityStatsLevelsInnerBuilder> {
  @BuiltValueField(wireName: r'level')
  String get level;

  @BuiltValueField(wireName: r'share_bp')
  int get shareBp;

  QualityStatsLevelsInner._();

  factory QualityStatsLevelsInner([void updates(QualityStatsLevelsInnerBuilder b)]) = _$QualityStatsLevelsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(QualityStatsLevelsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<QualityStatsLevelsInner> get serializer => _$QualityStatsLevelsInnerSerializer();
}

class _$QualityStatsLevelsInnerSerializer implements PrimitiveSerializer<QualityStatsLevelsInner> {
  @override
  final Iterable<Type> types = const [QualityStatsLevelsInner, _$QualityStatsLevelsInner];

  @override
  final String wireName = r'QualityStatsLevelsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    QualityStatsLevelsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'level';
    yield serializers.serialize(
      object.level,
      specifiedType: const FullType(String),
    );
    yield r'share_bp';
    yield serializers.serialize(
      object.shareBp,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    QualityStatsLevelsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required QualityStatsLevelsInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'level':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.level = valueDes;
          break;
        case r'share_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.shareBp = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  QualityStatsLevelsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = QualityStatsLevelsInnerBuilder();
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


