//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'interpret_response_filter_merchants_inner.g.dart';

/// InterpretResponseFilterMerchantsInner
///
/// Properties:
/// * [merchantKey]
/// * [displayNameFa]
/// * [score]
/// * [categoryId]
@BuiltValue()
abstract class InterpretResponseFilterMerchantsInner implements Built<InterpretResponseFilterMerchantsInner, InterpretResponseFilterMerchantsInnerBuilder> {
  @BuiltValueField(wireName: r'merchant_key')
  String? get merchantKey;

  @BuiltValueField(wireName: r'display_name_fa')
  String? get displayNameFa;

  @BuiltValueField(wireName: r'score')
  num? get score;

  @BuiltValueField(wireName: r'category_id')
  String? get categoryId;

  InterpretResponseFilterMerchantsInner._();

  factory InterpretResponseFilterMerchantsInner([void updates(InterpretResponseFilterMerchantsInnerBuilder b)]) = _$InterpretResponseFilterMerchantsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InterpretResponseFilterMerchantsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InterpretResponseFilterMerchantsInner> get serializer => _$InterpretResponseFilterMerchantsInnerSerializer();
}

class _$InterpretResponseFilterMerchantsInnerSerializer implements PrimitiveSerializer<InterpretResponseFilterMerchantsInner> {
  @override
  final Iterable<Type> types = const [InterpretResponseFilterMerchantsInner, _$InterpretResponseFilterMerchantsInner];

  @override
  final String wireName = r'InterpretResponseFilterMerchantsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InterpretResponseFilterMerchantsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.merchantKey != null) {
      yield r'merchant_key';
      yield serializers.serialize(
        object.merchantKey,
        specifiedType: const FullType(String),
      );
    }
    if (object.displayNameFa != null) {
      yield r'display_name_fa';
      yield serializers.serialize(
        object.displayNameFa,
        specifiedType: const FullType(String),
      );
    }
    if (object.score != null) {
      yield r'score';
      yield serializers.serialize(
        object.score,
        specifiedType: const FullType(num),
      );
    }
    if (object.categoryId != null) {
      yield r'category_id';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    InterpretResponseFilterMerchantsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required InterpretResponseFilterMerchantsInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'merchant_key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.merchantKey = valueDes;
          break;
        case r'display_name_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.displayNameFa = valueDes;
          break;
        case r'score':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(num),
          ) as num?;
          if (valueDes == null) continue;
          result.score = valueDes;
          break;
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InterpretResponseFilterMerchantsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InterpretResponseFilterMerchantsInnerBuilder();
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
