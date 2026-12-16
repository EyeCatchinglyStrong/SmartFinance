//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'taxonomy_id_mapping_inner.g.dart';

/// TaxonomyIdMappingInner
///
/// Properties:
/// * [oldId] 
/// * [newId] 
@BuiltValue()
abstract class TaxonomyIdMappingInner implements Built<TaxonomyIdMappingInner, TaxonomyIdMappingInnerBuilder> {
  @BuiltValueField(wireName: r'old_id')
  String get oldId;

  @BuiltValueField(wireName: r'new_id')
  String get newId;

  TaxonomyIdMappingInner._();

  factory TaxonomyIdMappingInner([void updates(TaxonomyIdMappingInnerBuilder b)]) = _$TaxonomyIdMappingInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TaxonomyIdMappingInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TaxonomyIdMappingInner> get serializer => _$TaxonomyIdMappingInnerSerializer();
}

class _$TaxonomyIdMappingInnerSerializer implements PrimitiveSerializer<TaxonomyIdMappingInner> {
  @override
  final Iterable<Type> types = const [TaxonomyIdMappingInner, _$TaxonomyIdMappingInner];

  @override
  final String wireName = r'TaxonomyIdMappingInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TaxonomyIdMappingInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'old_id';
    yield serializers.serialize(
      object.oldId,
      specifiedType: const FullType(String),
    );
    yield r'new_id';
    yield serializers.serialize(
      object.newId,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TaxonomyIdMappingInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TaxonomyIdMappingInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'old_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.oldId = valueDes;
          break;
        case r'new_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.newId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TaxonomyIdMappingInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TaxonomyIdMappingInnerBuilder();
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


