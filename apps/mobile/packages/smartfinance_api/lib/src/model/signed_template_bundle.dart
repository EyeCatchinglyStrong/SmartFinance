//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'signed_template_bundle.g.dart';

/// SignedTemplateBundle
///
/// Properties:
/// * [bundleVersion] 
/// * [taxonomyVersion] 
/// * [keyId] 
/// * [signature] - Ed25519 signature (base64url) over the exact bytes of `bundle` after base64url decoding
/// * [publishedAt] 
/// * [bundle] - base64url of canonical JSON (RFC 8785) matching catalog/templates/bundle.schema.json
@BuiltValue()
abstract class SignedTemplateBundle implements Built<SignedTemplateBundle, SignedTemplateBundleBuilder> {
  @BuiltValueField(wireName: r'bundle_version')
  int get bundleVersion;

  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  @BuiltValueField(wireName: r'key_id')
  String get keyId;

  /// Ed25519 signature (base64url) over the exact bytes of `bundle` after base64url decoding
  @BuiltValueField(wireName: r'signature')
  String get signature;

  @BuiltValueField(wireName: r'published_at')
  DateTime get publishedAt;

  /// base64url of canonical JSON (RFC 8785) matching catalog/templates/bundle.schema.json
  @BuiltValueField(wireName: r'bundle')
  String get bundle;

  SignedTemplateBundle._();

  factory SignedTemplateBundle([void updates(SignedTemplateBundleBuilder b)]) = _$SignedTemplateBundle;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SignedTemplateBundleBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SignedTemplateBundle> get serializer => _$SignedTemplateBundleSerializer();
}

class _$SignedTemplateBundleSerializer implements PrimitiveSerializer<SignedTemplateBundle> {
  @override
  final Iterable<Type> types = const [SignedTemplateBundle, _$SignedTemplateBundle];

  @override
  final String wireName = r'SignedTemplateBundle';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SignedTemplateBundle object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'bundle_version';
    yield serializers.serialize(
      object.bundleVersion,
      specifiedType: const FullType(int),
    );
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
    yield r'key_id';
    yield serializers.serialize(
      object.keyId,
      specifiedType: const FullType(String),
    );
    yield r'signature';
    yield serializers.serialize(
      object.signature,
      specifiedType: const FullType(String),
    );
    yield r'published_at';
    yield serializers.serialize(
      object.publishedAt,
      specifiedType: const FullType(DateTime),
    );
    yield r'bundle';
    yield serializers.serialize(
      object.bundle,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SignedTemplateBundle object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SignedTemplateBundleBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'bundle_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.bundleVersion = valueDes;
          break;
        case r'taxonomy_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.taxonomyVersion = valueDes;
          break;
        case r'key_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.keyId = valueDes;
          break;
        case r'signature':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.signature = valueDes;
          break;
        case r'published_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.publishedAt = valueDes;
          break;
        case r'bundle':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.bundle = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SignedTemplateBundle deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SignedTemplateBundleBuilder();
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


