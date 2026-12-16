//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/prediction_dto_alternatives_inner.dart';
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/class_level_server.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'prediction_dto.g.dart';

/// PredictionDto
///
/// Properties:
/// * [itemId] 
/// * [categoryId] 
/// * [confidence] - Calibrated probability (not money)
/// * [level] 
/// * [modelId] 
/// * [promptVersion] 
/// * [alternatives] 
@BuiltValue()
abstract class PredictionDto implements Built<PredictionDto, PredictionDtoBuilder> {
  @BuiltValueField(wireName: r'item_id')
  String get itemId;

  @BuiltValueField(wireName: r'category_id')
  String? get categoryId;

  /// Calibrated probability (not money)
  @BuiltValueField(wireName: r'confidence')
  num get confidence;

  @BuiltValueField(wireName: r'level')
  ClassLevelServer get level;
  // enum levelEnum {  cache,  dictionary,  retrieval,  llm,  none,  };

  @BuiltValueField(wireName: r'model_id')
  String? get modelId;

  @BuiltValueField(wireName: r'prompt_version')
  String? get promptVersion;

  @BuiltValueField(wireName: r'alternatives')
  BuiltList<PredictionDtoAlternativesInner>? get alternatives;

  PredictionDto._();

  factory PredictionDto([void updates(PredictionDtoBuilder b)]) = _$PredictionDto;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PredictionDtoBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PredictionDto> get serializer => _$PredictionDtoSerializer();
}

class _$PredictionDtoSerializer implements PrimitiveSerializer<PredictionDto> {
  @override
  final Iterable<Type> types = const [PredictionDto, _$PredictionDto];

  @override
  final String wireName = r'PredictionDto';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PredictionDto object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'item_id';
    yield serializers.serialize(
      object.itemId,
      specifiedType: const FullType(String),
    );
    if (object.categoryId != null) {
      yield r'category_id';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'confidence';
    yield serializers.serialize(
      object.confidence,
      specifiedType: const FullType(num),
    );
    yield r'level';
    yield serializers.serialize(
      object.level,
      specifiedType: const FullType(ClassLevelServer),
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
    if (object.alternatives != null) {
      yield r'alternatives';
      yield serializers.serialize(
        object.alternatives,
        specifiedType: const FullType(BuiltList, [FullType(PredictionDtoAlternativesInner)]),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    PredictionDto object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PredictionDtoBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'item_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.itemId = valueDes;
          break;
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'confidence':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(num),
          ) as num;
          result.confidence = valueDes;
          break;
        case r'level':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ClassLevelServer),
          ) as ClassLevelServer;
          result.level = valueDes;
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
        case r'alternatives':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(PredictionDtoAlternativesInner)]),
          ) as BuiltList<PredictionDtoAlternativesInner>?;
          if (valueDes == null) continue;
          result.alternatives.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PredictionDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PredictionDtoBuilder();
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


