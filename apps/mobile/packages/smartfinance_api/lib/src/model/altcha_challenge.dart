//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'altcha_challenge.g.dart';

/// AltchaChallenge
///
/// Properties:
/// * [algorithm] 
/// * [challenge] 
/// * [maxnumber] 
/// * [salt] 
/// * [signature] 
@BuiltValue()
abstract class AltchaChallenge implements Built<AltchaChallenge, AltchaChallengeBuilder> {
  @BuiltValueField(wireName: r'algorithm')
  AltchaChallengeAlgorithmEnum get algorithm;
  // enum algorithmEnum {  SHA-256,  };

  @BuiltValueField(wireName: r'challenge')
  String get challenge;

  @BuiltValueField(wireName: r'maxnumber')
  int get maxnumber;

  @BuiltValueField(wireName: r'salt')
  String get salt;

  @BuiltValueField(wireName: r'signature')
  String get signature;

  AltchaChallenge._();

  factory AltchaChallenge([void updates(AltchaChallengeBuilder b)]) = _$AltchaChallenge;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AltchaChallengeBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AltchaChallenge> get serializer => _$AltchaChallengeSerializer();
}

class _$AltchaChallengeSerializer implements PrimitiveSerializer<AltchaChallenge> {
  @override
  final Iterable<Type> types = const [AltchaChallenge, _$AltchaChallenge];

  @override
  final String wireName = r'AltchaChallenge';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AltchaChallenge object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'algorithm';
    yield serializers.serialize(
      object.algorithm,
      specifiedType: const FullType(AltchaChallengeAlgorithmEnum),
    );
    yield r'challenge';
    yield serializers.serialize(
      object.challenge,
      specifiedType: const FullType(String),
    );
    yield r'maxnumber';
    yield serializers.serialize(
      object.maxnumber,
      specifiedType: const FullType(int),
    );
    yield r'salt';
    yield serializers.serialize(
      object.salt,
      specifiedType: const FullType(String),
    );
    yield r'signature';
    yield serializers.serialize(
      object.signature,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AltchaChallenge object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AltchaChallengeBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'algorithm':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(AltchaChallengeAlgorithmEnum),
          ) as AltchaChallengeAlgorithmEnum;
          result.algorithm = valueDes;
          break;
        case r'challenge':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.challenge = valueDes;
          break;
        case r'maxnumber':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.maxnumber = valueDes;
          break;
        case r'salt':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.salt = valueDes;
          break;
        case r'signature':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.signature = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AltchaChallenge deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AltchaChallengeBuilder();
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


class AltchaChallengeAlgorithmEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'SHA-256')
  static const AltchaChallengeAlgorithmEnum SHA_256 = _$altchaChallengeAlgorithmEnum_SHA_256;

  static Serializer<AltchaChallengeAlgorithmEnum> get serializer => _$altchaChallengeAlgorithmEnumSerializer;

  const AltchaChallengeAlgorithmEnum._(String name): super(name);

  static BuiltSet<AltchaChallengeAlgorithmEnum> get values => _$altchaChallengeAlgorithmEnumValues;
  static AltchaChallengeAlgorithmEnum valueOf(String name) => _$altchaChallengeAlgorithmEnumValueOf(name);
}

