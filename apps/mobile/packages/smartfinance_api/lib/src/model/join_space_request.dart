//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'join_space_request.g.dart';

/// JoinSpaceRequest
///
/// Properties:
/// * [inviteCode] 
/// * [nickname] - User-chosen display name, envelope-encrypted at rest, never logged.
/// * [claimMemberId] 
@BuiltValue()
abstract class JoinSpaceRequest implements Built<JoinSpaceRequest, JoinSpaceRequestBuilder> {
  @BuiltValueField(wireName: r'invite_code')
  String get inviteCode;

  /// User-chosen display name, envelope-encrypted at rest, never logged.
  @BuiltValueField(wireName: r'nickname')
  String get nickname;

  @BuiltValueField(wireName: r'claim_member_id')
  String? get claimMemberId;

  JoinSpaceRequest._();

  factory JoinSpaceRequest([void updates(JoinSpaceRequestBuilder b)]) = _$JoinSpaceRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(JoinSpaceRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<JoinSpaceRequest> get serializer => _$JoinSpaceRequestSerializer();
}

class _$JoinSpaceRequestSerializer implements PrimitiveSerializer<JoinSpaceRequest> {
  @override
  final Iterable<Type> types = const [JoinSpaceRequest, _$JoinSpaceRequest];

  @override
  final String wireName = r'JoinSpaceRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    JoinSpaceRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'invite_code';
    yield serializers.serialize(
      object.inviteCode,
      specifiedType: const FullType(String),
    );
    yield r'nickname';
    yield serializers.serialize(
      object.nickname,
      specifiedType: const FullType(String),
    );
    if (object.claimMemberId != null) {
      yield r'claim_member_id';
      yield serializers.serialize(
        object.claimMemberId,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    JoinSpaceRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required JoinSpaceRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'invite_code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.inviteCode = valueDes;
          break;
        case r'nickname':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.nickname = valueDes;
          break;
        case r'claim_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.claimMemberId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  JoinSpaceRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = JoinSpaceRequestBuilder();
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


