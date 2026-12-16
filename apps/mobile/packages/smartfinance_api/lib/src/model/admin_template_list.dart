//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/admin_template.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_template_list.g.dart';

/// AdminTemplateList
///
/// Properties:
/// * [bundleVersion] 
/// * [bundleSha256] 
/// * [keyId] 
/// * [templates] 
@BuiltValue()
abstract class AdminTemplateList implements Built<AdminTemplateList, AdminTemplateListBuilder> {
  @BuiltValueField(wireName: r'bundle_version')
  int get bundleVersion;

  @BuiltValueField(wireName: r'bundle_sha256')
  String get bundleSha256;

  @BuiltValueField(wireName: r'key_id')
  String get keyId;

  @BuiltValueField(wireName: r'templates')
  BuiltList<AdminTemplate> get templates;

  AdminTemplateList._();

  factory AdminTemplateList([void updates(AdminTemplateListBuilder b)]) = _$AdminTemplateList;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminTemplateListBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminTemplateList> get serializer => _$AdminTemplateListSerializer();
}

class _$AdminTemplateListSerializer implements PrimitiveSerializer<AdminTemplateList> {
  @override
  final Iterable<Type> types = const [AdminTemplateList, _$AdminTemplateList];

  @override
  final String wireName = r'AdminTemplateList';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminTemplateList object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'bundle_version';
    yield serializers.serialize(
      object.bundleVersion,
      specifiedType: const FullType(int),
    );
    yield r'bundle_sha256';
    yield serializers.serialize(
      object.bundleSha256,
      specifiedType: const FullType(String),
    );
    yield r'key_id';
    yield serializers.serialize(
      object.keyId,
      specifiedType: const FullType(String),
    );
    yield r'templates';
    yield serializers.serialize(
      object.templates,
      specifiedType: const FullType(BuiltList, [FullType(AdminTemplate)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminTemplateList object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminTemplateListBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'bundle_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.bundleVersion = valueDes;
          break;
        case r'bundle_sha256':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.bundleSha256 = valueDes;
          break;
        case r'key_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.keyId = valueDes;
          break;
        case r'templates':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(AdminTemplate)]),
          ) as BuiltList<AdminTemplate>;
          result.templates.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminTemplateList deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminTemplateListBuilder();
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


