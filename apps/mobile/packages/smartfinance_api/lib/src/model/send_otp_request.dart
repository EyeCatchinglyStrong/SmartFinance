//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/otp_channel.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'send_otp_request.g.dart';

/// SendOtpRequest
///
/// Properties:
/// * [phone] - E.164 Iranian mobile
/// * [channel] 
/// * [captcha] - ALTCHA solution payload, base64
@BuiltValue()
abstract class SendOtpRequest implements Built<SendOtpRequest, SendOtpRequestBuilder> {
  /// E.164 Iranian mobile
  @BuiltValueField(wireName: r'phone')
  String get phone;

  @BuiltValueField(wireName: r'channel')
  OtpChannel get channel;
  // enum channelEnum {  sms,  bale,  };

  /// ALTCHA solution payload, base64
  @BuiltValueField(wireName: r'captcha')
  String get captcha;

  SendOtpRequest._();

  factory SendOtpRequest([void updates(SendOtpRequestBuilder b)]) = _$SendOtpRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SendOtpRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SendOtpRequest> get serializer => _$SendOtpRequestSerializer();
}

class _$SendOtpRequestSerializer implements PrimitiveSerializer<SendOtpRequest> {
  @override
  final Iterable<Type> types = const [SendOtpRequest, _$SendOtpRequest];

  @override
  final String wireName = r'SendOtpRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SendOtpRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'phone';
    yield serializers.serialize(
      object.phone,
      specifiedType: const FullType(String),
    );
    yield r'channel';
    yield serializers.serialize(
      object.channel,
      specifiedType: const FullType(OtpChannel),
    );
    yield r'captcha';
    yield serializers.serialize(
      object.captcha,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SendOtpRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SendOtpRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'phone':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.phone = valueDes;
          break;
        case r'channel':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(OtpChannel),
          ) as OtpChannel;
          result.channel = valueDes;
          break;
        case r'captcha':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.captcha = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SendOtpRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SendOtpRequestBuilder();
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


