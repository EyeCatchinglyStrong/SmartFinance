//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/me.dart';
import 'package:smartfinance_api/src/model/token_pair.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'verify_otp_response.g.dart';

/// VerifyOtpResponse
///
/// Properties:
/// * [user] 
/// * [tokens] 
/// * [isNewUser] 
@BuiltValue()
abstract class VerifyOtpResponse implements Built<VerifyOtpResponse, VerifyOtpResponseBuilder> {
  @BuiltValueField(wireName: r'user')
  Me get user;

  @BuiltValueField(wireName: r'tokens')
  TokenPair get tokens;

  @BuiltValueField(wireName: r'is_new_user')
  bool get isNewUser;

  VerifyOtpResponse._();

  factory VerifyOtpResponse([void updates(VerifyOtpResponseBuilder b)]) = _$VerifyOtpResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VerifyOtpResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<VerifyOtpResponse> get serializer => _$VerifyOtpResponseSerializer();
}

class _$VerifyOtpResponseSerializer implements PrimitiveSerializer<VerifyOtpResponse> {
  @override
  final Iterable<Type> types = const [VerifyOtpResponse, _$VerifyOtpResponse];

  @override
  final String wireName = r'VerifyOtpResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VerifyOtpResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'user';
    yield serializers.serialize(
      object.user,
      specifiedType: const FullType(Me),
    );
    yield r'tokens';
    yield serializers.serialize(
      object.tokens,
      specifiedType: const FullType(TokenPair),
    );
    yield r'is_new_user';
    yield serializers.serialize(
      object.isNewUser,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    VerifyOtpResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VerifyOtpResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'user':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Me),
          ) as Me;
          result.user.replace(valueDes);
          break;
        case r'tokens':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(TokenPair),
          ) as TokenPair;
          result.tokens.replace(valueDes);
          break;
        case r'is_new_user':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.isNewUser = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VerifyOtpResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VerifyOtpResponseBuilder();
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


