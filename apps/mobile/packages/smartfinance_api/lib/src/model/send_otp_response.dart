//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/otp_channel.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'send_otp_response.g.dart';

/// SendOtpResponse
///
/// Properties:
/// * [expiresIn] - seconds the code is valid (120)
/// * [resendAfter] - seconds until resend is allowed (60)
/// * [channel] 
@BuiltValue()
abstract class SendOtpResponse implements Built<SendOtpResponse, SendOtpResponseBuilder> {
  /// seconds the code is valid (120)
  @BuiltValueField(wireName: r'expires_in')
  int get expiresIn;

  /// seconds until resend is allowed (60)
  @BuiltValueField(wireName: r'resend_after')
  int get resendAfter;

  @BuiltValueField(wireName: r'channel')
  OtpChannel get channel;
  // enum channelEnum {  sms,  bale,  };

  SendOtpResponse._();

  factory SendOtpResponse([void updates(SendOtpResponseBuilder b)]) = _$SendOtpResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SendOtpResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SendOtpResponse> get serializer => _$SendOtpResponseSerializer();
}

class _$SendOtpResponseSerializer implements PrimitiveSerializer<SendOtpResponse> {
  @override
  final Iterable<Type> types = const [SendOtpResponse, _$SendOtpResponse];

  @override
  final String wireName = r'SendOtpResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SendOtpResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'expires_in';
    yield serializers.serialize(
      object.expiresIn,
      specifiedType: const FullType(int),
    );
    yield r'resend_after';
    yield serializers.serialize(
      object.resendAfter,
      specifiedType: const FullType(int),
    );
    yield r'channel';
    yield serializers.serialize(
      object.channel,
      specifiedType: const FullType(OtpChannel),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SendOtpResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SendOtpResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'expires_in':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.expiresIn = valueDes;
          break;
        case r'resend_after':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.resendAfter = valueDes;
          break;
        case r'channel':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(OtpChannel),
          ) as OtpChannel;
          result.channel = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SendOtpResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SendOtpResponseBuilder();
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


