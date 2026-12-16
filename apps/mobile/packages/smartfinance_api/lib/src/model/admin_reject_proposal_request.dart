//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_reject_proposal_request.g.dart';

/// AdminRejectProposalRequest
///
/// Properties:
/// * [reason] 
@BuiltValue()
abstract class AdminRejectProposalRequest implements Built<AdminRejectProposalRequest, AdminRejectProposalRequestBuilder> {
  @BuiltValueField(wireName: r'reason')
  String get reason;

  AdminRejectProposalRequest._();

  factory AdminRejectProposalRequest([void updates(AdminRejectProposalRequestBuilder b)]) = _$AdminRejectProposalRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminRejectProposalRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminRejectProposalRequest> get serializer => _$AdminRejectProposalRequestSerializer();
}

class _$AdminRejectProposalRequestSerializer implements PrimitiveSerializer<AdminRejectProposalRequest> {
  @override
  final Iterable<Type> types = const [AdminRejectProposalRequest, _$AdminRejectProposalRequest];

  @override
  final String wireName = r'AdminRejectProposalRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminRejectProposalRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'reason';
    yield serializers.serialize(
      object.reason,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminRejectProposalRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminRejectProposalRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'reason':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.reason = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminRejectProposalRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminRejectProposalRequestBuilder();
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


