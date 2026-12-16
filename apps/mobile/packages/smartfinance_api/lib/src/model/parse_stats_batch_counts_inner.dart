//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'parse_stats_batch_counts_inner.g.dart';

/// ParseStatsBatchCountsInner
///
/// Properties:
/// * [templateId] 
/// * [matched] 
/// * [fallback] 
@BuiltValue()
abstract class ParseStatsBatchCountsInner implements Built<ParseStatsBatchCountsInner, ParseStatsBatchCountsInnerBuilder> {
  @BuiltValueField(wireName: r'template_id')
  String get templateId;

  @BuiltValueField(wireName: r'matched')
  int get matched;

  @BuiltValueField(wireName: r'fallback')
  int get fallback;

  ParseStatsBatchCountsInner._();

  factory ParseStatsBatchCountsInner([void updates(ParseStatsBatchCountsInnerBuilder b)]) = _$ParseStatsBatchCountsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ParseStatsBatchCountsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ParseStatsBatchCountsInner> get serializer => _$ParseStatsBatchCountsInnerSerializer();
}

class _$ParseStatsBatchCountsInnerSerializer implements PrimitiveSerializer<ParseStatsBatchCountsInner> {
  @override
  final Iterable<Type> types = const [ParseStatsBatchCountsInner, _$ParseStatsBatchCountsInner];

  @override
  final String wireName = r'ParseStatsBatchCountsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ParseStatsBatchCountsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'template_id';
    yield serializers.serialize(
      object.templateId,
      specifiedType: const FullType(String),
    );
    yield r'matched';
    yield serializers.serialize(
      object.matched,
      specifiedType: const FullType(int),
    );
    yield r'fallback';
    yield serializers.serialize(
      object.fallback,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ParseStatsBatchCountsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ParseStatsBatchCountsInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'template_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.templateId = valueDes;
          break;
        case r'matched':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.matched = valueDes;
          break;
        case r'fallback':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.fallback = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ParseStatsBatchCountsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ParseStatsBatchCountsInnerBuilder();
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


