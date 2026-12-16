//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/prediction_dto.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'classify_response.g.dart';

/// ClassifyResponse
///
/// Properties:
/// * [predictions] 
@BuiltValue()
abstract class ClassifyResponse implements Built<ClassifyResponse, ClassifyResponseBuilder> {
  @BuiltValueField(wireName: r'predictions')
  BuiltList<PredictionDto> get predictions;

  ClassifyResponse._();

  factory ClassifyResponse([void updates(ClassifyResponseBuilder b)]) = _$ClassifyResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ClassifyResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ClassifyResponse> get serializer => _$ClassifyResponseSerializer();
}

class _$ClassifyResponseSerializer implements PrimitiveSerializer<ClassifyResponse> {
  @override
  final Iterable<Type> types = const [ClassifyResponse, _$ClassifyResponse];

  @override
  final String wireName = r'ClassifyResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ClassifyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'predictions';
    yield serializers.serialize(
      object.predictions,
      specifiedType: const FullType(BuiltList, [FullType(PredictionDto)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ClassifyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ClassifyResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'predictions':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(PredictionDto)]),
          ) as BuiltList<PredictionDto>;
          result.predictions.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ClassifyResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ClassifyResponseBuilder();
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


