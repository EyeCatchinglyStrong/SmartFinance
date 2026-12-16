//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/template_proposal.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_list_proposals200_response.g.dart';

/// AdminListProposals200Response
///
/// Properties:
/// * [proposals] 
@BuiltValue()
abstract class AdminListProposals200Response implements Built<AdminListProposals200Response, AdminListProposals200ResponseBuilder> {
  @BuiltValueField(wireName: r'proposals')
  BuiltList<TemplateProposal> get proposals;

  AdminListProposals200Response._();

  factory AdminListProposals200Response([void updates(AdminListProposals200ResponseBuilder b)]) = _$AdminListProposals200Response;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminListProposals200ResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminListProposals200Response> get serializer => _$AdminListProposals200ResponseSerializer();
}

class _$AdminListProposals200ResponseSerializer implements PrimitiveSerializer<AdminListProposals200Response> {
  @override
  final Iterable<Type> types = const [AdminListProposals200Response, _$AdminListProposals200Response];

  @override
  final String wireName = r'AdminListProposals200Response';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminListProposals200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'proposals';
    yield serializers.serialize(
      object.proposals,
      specifiedType: const FullType(BuiltList, [FullType(TemplateProposal)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminListProposals200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminListProposals200ResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'proposals':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(TemplateProposal)]),
          ) as BuiltList<TemplateProposal>;
          result.proposals.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminListProposals200Response deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminListProposals200ResponseBuilder();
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


