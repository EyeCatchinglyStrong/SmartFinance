//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/taxonomy_id_mapping_inner.dart';
import 'package:smartfinance_api/src/model/taxonomy_category.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'taxonomy.g.dart';

/// Taxonomy
///
/// Properties:
/// * [taxonomyVersion] 
/// * [idMapping] 
/// * [categories] 
@BuiltValue()
abstract class Taxonomy implements Built<Taxonomy, TaxonomyBuilder> {
  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  @BuiltValueField(wireName: r'id_mapping')
  BuiltList<TaxonomyIdMappingInner> get idMapping;

  @BuiltValueField(wireName: r'categories')
  BuiltList<TaxonomyCategory> get categories;

  Taxonomy._();

  factory Taxonomy([void updates(TaxonomyBuilder b)]) = _$Taxonomy;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TaxonomyBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Taxonomy> get serializer => _$TaxonomySerializer();
}

class _$TaxonomySerializer implements PrimitiveSerializer<Taxonomy> {
  @override
  final Iterable<Type> types = const [Taxonomy, _$Taxonomy];

  @override
  final String wireName = r'Taxonomy';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Taxonomy object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
    yield r'id_mapping';
    yield serializers.serialize(
      object.idMapping,
      specifiedType: const FullType(BuiltList, [FullType(TaxonomyIdMappingInner)]),
    );
    yield r'categories';
    yield serializers.serialize(
      object.categories,
      specifiedType: const FullType(BuiltList, [FullType(TaxonomyCategory)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    Taxonomy object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TaxonomyBuilder result,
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
        case r'id_mapping':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(TaxonomyIdMappingInner)]),
          ) as BuiltList<TaxonomyIdMappingInner>;
          result.idMapping.replace(valueDes);
          break;
        case r'categories':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(TaxonomyCategory)]),
          ) as BuiltList<TaxonomyCategory>;
          result.categories.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Taxonomy deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TaxonomyBuilder();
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


