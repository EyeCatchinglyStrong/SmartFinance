//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/template_draft.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_list_drafts200_response.g.dart';

/// AdminListDrafts200Response
///
/// Properties:
/// * [drafts] 
@BuiltValue()
abstract class AdminListDrafts200Response implements Built<AdminListDrafts200Response, AdminListDrafts200ResponseBuilder> {
  @BuiltValueField(wireName: r'drafts')
  BuiltList<TemplateDraft> get drafts;

  AdminListDrafts200Response._();

  factory AdminListDrafts200Response([void updates(AdminListDrafts200ResponseBuilder b)]) = _$AdminListDrafts200Response;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminListDrafts200ResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminListDrafts200Response> get serializer => _$AdminListDrafts200ResponseSerializer();
}

class _$AdminListDrafts200ResponseSerializer implements PrimitiveSerializer<AdminListDrafts200Response> {
  @override
  final Iterable<Type> types = const [AdminListDrafts200Response, _$AdminListDrafts200Response];

  @override
  final String wireName = r'AdminListDrafts200Response';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminListDrafts200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'drafts';
    yield serializers.serialize(
      object.drafts,
      specifiedType: const FullType(BuiltList, [FullType(TemplateDraft)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminListDrafts200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminListDrafts200ResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'drafts':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(TemplateDraft)]),
          ) as BuiltList<TemplateDraft>;
          result.drafts.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminListDrafts200Response deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminListDrafts200ResponseBuilder();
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


