//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/classify_item.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'classify_job_request.g.dart';

/// ClassifyJobRequest
///
/// Properties:
/// * [taxonomyVersion] 
/// * [items] 
@BuiltValue()
abstract class ClassifyJobRequest implements Built<ClassifyJobRequest, ClassifyJobRequestBuilder> {
  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  @BuiltValueField(wireName: r'items')
  BuiltList<ClassifyItem> get items;

  ClassifyJobRequest._();

  factory ClassifyJobRequest([void updates(ClassifyJobRequestBuilder b)]) = _$ClassifyJobRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ClassifyJobRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ClassifyJobRequest> get serializer => _$ClassifyJobRequestSerializer();
}

class _$ClassifyJobRequestSerializer implements PrimitiveSerializer<ClassifyJobRequest> {
  @override
  final Iterable<Type> types = const [ClassifyJobRequest, _$ClassifyJobRequest];

  @override
  final String wireName = r'ClassifyJobRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ClassifyJobRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
    yield r'items';
    yield serializers.serialize(
      object.items,
      specifiedType: const FullType(BuiltList, [FullType(ClassifyItem)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ClassifyJobRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ClassifyJobRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'taxonomy_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.taxonomyVersion = valueDes;
          break;
        case r'items':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(ClassifyItem)]),
          ) as BuiltList<ClassifyItem>;
          result.items.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ClassifyJobRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ClassifyJobRequestBuilder();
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


