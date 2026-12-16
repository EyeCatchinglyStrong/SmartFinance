//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'publish_bundle_request.g.dart';

/// PublishBundleRequest
///
/// Properties:
/// * [draftIds] 
/// * [totp] 
/// * [expectedActiveVersion] 
@BuiltValue()
abstract class PublishBundleRequest implements Built<PublishBundleRequest, PublishBundleRequestBuilder> {
  @BuiltValueField(wireName: r'draft_ids')
  BuiltList<String> get draftIds;

  @BuiltValueField(wireName: r'totp')
  String get totp;

  @BuiltValueField(wireName: r'expected_active_version')
  int get expectedActiveVersion;

  PublishBundleRequest._();

  factory PublishBundleRequest([void updates(PublishBundleRequestBuilder b)]) = _$PublishBundleRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PublishBundleRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PublishBundleRequest> get serializer => _$PublishBundleRequestSerializer();
}

class _$PublishBundleRequestSerializer implements PrimitiveSerializer<PublishBundleRequest> {
  @override
  final Iterable<Type> types = const [PublishBundleRequest, _$PublishBundleRequest];

  @override
  final String wireName = r'PublishBundleRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PublishBundleRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'draft_ids';
    yield serializers.serialize(
      object.draftIds,
      specifiedType: const FullType(BuiltList, [FullType(String)]),
    );
    yield r'totp';
    yield serializers.serialize(
      object.totp,
      specifiedType: const FullType(String),
    );
    yield r'expected_active_version';
    yield serializers.serialize(
      object.expectedActiveVersion,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    PublishBundleRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required PublishBundleRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'draft_ids':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(String)]),
          ) as BuiltList<String>;
          result.draftIds.replace(valueDes);
          break;
        case r'totp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.totp = valueDes;
          break;
        case r'expected_active_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.expectedActiveVersion = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PublishBundleRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PublishBundleRequestBuilder();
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


