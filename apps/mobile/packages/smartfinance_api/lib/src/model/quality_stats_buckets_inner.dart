//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'quality_stats_buckets_inner.g.dart';

/// QualityStatsBucketsInner
///
/// Properties:
/// * [minBp] 
/// * [maxBp] 
/// * [shareBp] 
@BuiltValue()
abstract class QualityStatsBucketsInner implements Built<QualityStatsBucketsInner, QualityStatsBucketsInnerBuilder> {
  @BuiltValueField(wireName: r'min_bp')
  int get minBp;

  @BuiltValueField(wireName: r'max_bp')
  int get maxBp;

  @BuiltValueField(wireName: r'share_bp')
  int get shareBp;

  QualityStatsBucketsInner._();

  factory QualityStatsBucketsInner([void updates(QualityStatsBucketsInnerBuilder b)]) = _$QualityStatsBucketsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(QualityStatsBucketsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<QualityStatsBucketsInner> get serializer => _$QualityStatsBucketsInnerSerializer();
}

class _$QualityStatsBucketsInnerSerializer implements PrimitiveSerializer<QualityStatsBucketsInner> {
  @override
  final Iterable<Type> types = const [QualityStatsBucketsInner, _$QualityStatsBucketsInner];

  @override
  final String wireName = r'QualityStatsBucketsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    QualityStatsBucketsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'min_bp';
    yield serializers.serialize(
      object.minBp,
      specifiedType: const FullType(int),
    );
    yield r'max_bp';
    yield serializers.serialize(
      object.maxBp,
      specifiedType: const FullType(int),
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
    QualityStatsBucketsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required QualityStatsBucketsInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'min_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.minBp = valueDes;
          break;
        case r'max_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.maxBp = valueDes;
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
  QualityStatsBucketsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = QualityStatsBucketsInnerBuilder();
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


