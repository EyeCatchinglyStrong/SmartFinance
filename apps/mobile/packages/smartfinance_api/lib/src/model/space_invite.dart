//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_invite.g.dart';

/// SpaceInvite
///
/// Properties:
/// * [inviteCode] 
/// * [inviteExpiresAt] 
@BuiltValue()
abstract class SpaceInvite implements Built<SpaceInvite, SpaceInviteBuilder> {
  @BuiltValueField(wireName: r'invite_code')
  String get inviteCode;

  @BuiltValueField(wireName: r'invite_expires_at')
  DateTime get inviteExpiresAt;

  SpaceInvite._();

  factory SpaceInvite([void updates(SpaceInviteBuilder b)]) = _$SpaceInvite;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceInviteBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceInvite> get serializer => _$SpaceInviteSerializer();
}

class _$SpaceInviteSerializer implements PrimitiveSerializer<SpaceInvite> {
  @override
  final Iterable<Type> types = const [SpaceInvite, _$SpaceInvite];

  @override
  final String wireName = r'SpaceInvite';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceInvite object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'invite_code';
    yield serializers.serialize(
      object.inviteCode,
      specifiedType: const FullType(String),
    );
    yield r'invite_expires_at';
    yield serializers.serialize(
      object.inviteExpiresAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceInvite object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceInviteBuilder result,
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
        case r'invite_expires_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.inviteExpiresAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceInvite deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceInviteBuilder();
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


