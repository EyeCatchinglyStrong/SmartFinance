//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'update_draft_request.g.dart';

/// UpdateDraftRequest
///
/// Properties:
/// * [yaml] 
/// * [version] 
@BuiltValue()
abstract class UpdateDraftRequest implements Built<UpdateDraftRequest, UpdateDraftRequestBuilder> {
  @BuiltValueField(wireName: r'yaml')
  String get yaml;

  @BuiltValueField(wireName: r'version')
  int get version;

  UpdateDraftRequest._();

  factory UpdateDraftRequest([void updates(UpdateDraftRequestBuilder b)]) = _$UpdateDraftRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(UpdateDraftRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<UpdateDraftRequest> get serializer => _$UpdateDraftRequestSerializer();
}

class _$UpdateDraftRequestSerializer implements PrimitiveSerializer<UpdateDraftRequest> {
  @override
  final Iterable<Type> types = const [UpdateDraftRequest, _$UpdateDraftRequest];

  @override
  final String wireName = r'UpdateDraftRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    UpdateDraftRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'yaml';
    yield serializers.serialize(
      object.yaml,
      specifiedType: const FullType(String),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    UpdateDraftRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required UpdateDraftRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'yaml':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.yaml = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  UpdateDraftRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = UpdateDraftRequestBuilder();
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


