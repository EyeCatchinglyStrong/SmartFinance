//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/bundle_info.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_list_bundles200_response.g.dart';

/// AdminListBundles200Response
///
/// Properties:
/// * [bundles] 
@BuiltValue()
abstract class AdminListBundles200Response implements Built<AdminListBundles200Response, AdminListBundles200ResponseBuilder> {
  @BuiltValueField(wireName: r'bundles')
  BuiltList<BundleInfo> get bundles;

  AdminListBundles200Response._();

  factory AdminListBundles200Response([void updates(AdminListBundles200ResponseBuilder b)]) = _$AdminListBundles200Response;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminListBundles200ResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminListBundles200Response> get serializer => _$AdminListBundles200ResponseSerializer();
}

class _$AdminListBundles200ResponseSerializer implements PrimitiveSerializer<AdminListBundles200Response> {
  @override
  final Iterable<Type> types = const [AdminListBundles200Response, _$AdminListBundles200Response];

  @override
  final String wireName = r'AdminListBundles200Response';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminListBundles200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'bundles';
    yield serializers.serialize(
      object.bundles,
      specifiedType: const FullType(BuiltList, [FullType(BundleInfo)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminListBundles200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminListBundles200ResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'bundles':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(BundleInfo)]),
          ) as BuiltList<BundleInfo>;
          result.bundles.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminListBundles200Response deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminListBundles200ResponseBuilder();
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


