//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'device_challenge.g.dart';

/// DeviceChallenge
///
/// Properties:
/// * [nonce] 
/// * [expiresAt] 
@BuiltValue()
abstract class DeviceChallenge implements Built<DeviceChallenge, DeviceChallengeBuilder> {
  @BuiltValueField(wireName: r'nonce')
  String get nonce;

  @BuiltValueField(wireName: r'expires_at')
  DateTime get expiresAt;

  DeviceChallenge._();

  factory DeviceChallenge([void updates(DeviceChallengeBuilder b)]) = _$DeviceChallenge;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DeviceChallengeBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DeviceChallenge> get serializer => _$DeviceChallengeSerializer();
}

class _$DeviceChallengeSerializer implements PrimitiveSerializer<DeviceChallenge> {
  @override
  final Iterable<Type> types = const [DeviceChallenge, _$DeviceChallenge];

  @override
  final String wireName = r'DeviceChallenge';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DeviceChallenge object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'nonce';
    yield serializers.serialize(
      object.nonce,
      specifiedType: const FullType(String),
    );
    yield r'expires_at';
    yield serializers.serialize(
      object.expiresAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DeviceChallenge object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DeviceChallengeBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'nonce':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.nonce = valueDes;
          break;
        case r'expires_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.expiresAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DeviceChallenge deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DeviceChallengeBuilder();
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


