//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/interpret_response_filter.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'interpret_response.g.dart';

/// InterpretResponse
///
/// Properties:
/// * [filter] 
/// * [explanationFa] 
/// * [confidence] 
/// * [modelId] 
/// * [promptVersion] 
@BuiltValue()
abstract class InterpretResponse implements Built<InterpretResponse, InterpretResponseBuilder> {
  @BuiltValueField(wireName: r'filter')
  InterpretResponseFilter get filter;

  @BuiltValueField(wireName: r'explanation_fa')
  String get explanationFa;

  @BuiltValueField(wireName: r'confidence')
  num get confidence;

  @BuiltValueField(wireName: r'model_id')
  String? get modelId;

  @BuiltValueField(wireName: r'prompt_version')
  String? get promptVersion;

  InterpretResponse._();

  factory InterpretResponse([void updates(InterpretResponseBuilder b)]) = _$InterpretResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InterpretResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InterpretResponse> get serializer => _$InterpretResponseSerializer();
}

class _$InterpretResponseSerializer implements PrimitiveSerializer<InterpretResponse> {
  @override
  final Iterable<Type> types = const [InterpretResponse, _$InterpretResponse];

  @override
  final String wireName = r'InterpretResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InterpretResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'filter';
    yield serializers.serialize(
      object.filter,
      specifiedType: const FullType(InterpretResponseFilter),
    );
    yield r'explanation_fa';
    yield serializers.serialize(
      object.explanationFa,
      specifiedType: const FullType(String),
    );
    yield r'confidence';
    yield serializers.serialize(
      object.confidence,
      specifiedType: const FullType(num),
    );
    if (object.modelId != null) {
      yield r'model_id';
      yield serializers.serialize(
        object.modelId,
        specifiedType: const FullType(String),
      );
    }
    if (object.promptVersion != null) {
      yield r'prompt_version';
      yield serializers.serialize(
        object.promptVersion,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    InterpretResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required InterpretResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'filter':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(InterpretResponseFilter),
          ) as InterpretResponseFilter;
          result.filter.replace(valueDes);
          break;
        case r'explanation_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.explanationFa = valueDes;
          break;
        case r'confidence':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(num),
          ) as num;
          result.confidence = valueDes;
          break;
        case r'model_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.modelId = valueDes;
          break;
        case r'prompt_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.promptVersion = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InterpretResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InterpretResponseBuilder();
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


