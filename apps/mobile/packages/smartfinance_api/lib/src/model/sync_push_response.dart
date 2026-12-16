//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/sync_push_result.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_push_response.g.dart';

/// SyncPushResponse
///
/// Properties:
/// * [results] 
/// * [serverCursor] 
@BuiltValue()
abstract class SyncPushResponse implements Built<SyncPushResponse, SyncPushResponseBuilder> {
  @BuiltValueField(wireName: r'results')
  BuiltList<SyncPushResult> get results;

  @BuiltValueField(wireName: r'server_cursor')
  String get serverCursor;

  SyncPushResponse._();

  factory SyncPushResponse([void updates(SyncPushResponseBuilder b)]) = _$SyncPushResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SyncPushResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncPushResponse> get serializer => _$SyncPushResponseSerializer();
}

class _$SyncPushResponseSerializer implements PrimitiveSerializer<SyncPushResponse> {
  @override
  final Iterable<Type> types = const [SyncPushResponse, _$SyncPushResponse];

  @override
  final String wireName = r'SyncPushResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncPushResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'results';
    yield serializers.serialize(
      object.results,
      specifiedType: const FullType(BuiltList, [FullType(SyncPushResult)]),
    );
    yield r'server_cursor';
    yield serializers.serialize(
      object.serverCursor,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SyncPushResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncPushResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'results':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SyncPushResult)]),
          ) as BuiltList<SyncPushResult>;
          result.results.replace(valueDes);
          break;
        case r'server_cursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.serverCursor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SyncPushResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SyncPushResponseBuilder();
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


