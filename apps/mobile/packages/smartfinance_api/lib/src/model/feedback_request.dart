//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'feedback_request.g.dart';

/// FeedbackRequest
///
/// Properties:
/// * [merchantText] 
/// * [merchantKey] 
/// * [fromCategoryId] 
/// * [toCategoryId] 
/// * [fromLevel] 
/// * [modelRef] 
/// * [taxonomyVersion] 
@BuiltValue()
abstract class FeedbackRequest implements Built<FeedbackRequest, FeedbackRequestBuilder> {
  @BuiltValueField(wireName: r'merchant_text')
  String get merchantText;

  @BuiltValueField(wireName: r'merchant_key')
  String get merchantKey;

  @BuiltValueField(wireName: r'from_category_id')
  String? get fromCategoryId;

  @BuiltValueField(wireName: r'to_category_id')
  String get toCategoryId;

  @BuiltValueField(wireName: r'from_level')
  String? get fromLevel;

  @BuiltValueField(wireName: r'model_ref')
  String? get modelRef;

  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  FeedbackRequest._();

  factory FeedbackRequest([void updates(FeedbackRequestBuilder b)]) = _$FeedbackRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(FeedbackRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<FeedbackRequest> get serializer => _$FeedbackRequestSerializer();
}

class _$FeedbackRequestSerializer implements PrimitiveSerializer<FeedbackRequest> {
  @override
  final Iterable<Type> types = const [FeedbackRequest, _$FeedbackRequest];

  @override
  final String wireName = r'FeedbackRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    FeedbackRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'merchant_text';
    yield serializers.serialize(
      object.merchantText,
      specifiedType: const FullType(String),
    );
    yield r'merchant_key';
    yield serializers.serialize(
      object.merchantKey,
      specifiedType: const FullType(String),
    );
    if (object.fromCategoryId != null) {
      yield r'from_category_id';
      yield serializers.serialize(
        object.fromCategoryId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'to_category_id';
    yield serializers.serialize(
      object.toCategoryId,
      specifiedType: const FullType(String),
    );
    if (object.fromLevel != null) {
      yield r'from_level';
      yield serializers.serialize(
        object.fromLevel,
        specifiedType: const FullType(String),
      );
    }
    if (object.modelRef != null) {
      yield r'model_ref';
      yield serializers.serialize(
        object.modelRef,
        specifiedType: const FullType(String),
      );
    }
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    FeedbackRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required FeedbackRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'merchant_text':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.merchantText = valueDes;
          break;
        case r'merchant_key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.merchantKey = valueDes;
          break;
        case r'from_category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.fromCategoryId = valueDes;
          break;
        case r'to_category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toCategoryId = valueDes;
          break;
        case r'from_level':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.fromLevel = valueDes;
          break;
        case r'model_ref':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.modelRef = valueDes;
          break;
        case r'taxonomy_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.taxonomyVersion = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  FeedbackRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = FeedbackRequestBuilder();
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


