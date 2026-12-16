//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'prediction_dto_alternatives_inner.g.dart';

/// PredictionDtoAlternativesInner
///
/// Properties:
/// * [categoryId] 
/// * [confidence] 
@BuiltValue()
abstract class PredictionDtoAlternativesInner implements Built<PredictionDtoAlternativesInner, PredictionDtoAlternativesInnerBuilder> {
  @BuiltValueField(wireName: r'category_id')
  String get categoryId;

  @BuiltValueField(wireName: r'confidence')
  num get confidence;

  PredictionDtoAlternativesInner._();

  factory PredictionDtoAlternativesInner([void updates(PredictionDtoAlternativesInnerBuilder b)]) = _$PredictionDtoAlternativesInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PredictionDtoAlternativesInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PredictionDtoAlternativesInner> get serializer => _$PredictionDtoAlternativesInnerSerializer();
}

class _$PredictionDtoAlternativesInnerSerializer implements PrimitiveSerializer<PredictionDtoAlternativesInner> {
  @override
  final Iterable<Type> types = const [PredictionDtoAlternativesInner, _$PredictionDtoAlternativesInner];

  @override
  final String wireName = r'PredictionDtoAlternativesInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PredictionDtoAlternativesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'category_id';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    yield r'confidence';
    yield serializers.serialize(
      object.confidence,
      specifiedType: const FullType(num),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PredictionDtoAlternativesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PredictionDtoAlternativesInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'confidence':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(num),
          ) as num;
          result.confidence = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PredictionDtoAlternativesInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PredictionDtoAlternativesInnerBuilder();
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


