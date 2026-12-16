//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_status.g.dart';

/// SyncStatus
///
/// Properties:
/// * [hasReplica] 
/// * [recordCount] 
/// * [lastPushAt] 
/// * [syncingDevices30d] 
/// * [serverCursor] 
@BuiltValue()
abstract class SyncStatus implements Built<SyncStatus, SyncStatusBuilder> {
  @BuiltValueField(wireName: r'has_replica')
  bool get hasReplica;

  @BuiltValueField(wireName: r'record_count')
  int get recordCount;

  @BuiltValueField(wireName: r'last_push_at')
  DateTime? get lastPushAt;

  @BuiltValueField(wireName: r'syncing_devices_30d')
  int get syncingDevices30d;

  @BuiltValueField(wireName: r'server_cursor')
  String get serverCursor;

  SyncStatus._();

  factory SyncStatus([void updates(SyncStatusBuilder b)]) = _$SyncStatus;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SyncStatusBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncStatus> get serializer => _$SyncStatusSerializer();
}

class _$SyncStatusSerializer implements PrimitiveSerializer<SyncStatus> {
  @override
  final Iterable<Type> types = const [SyncStatus, _$SyncStatus];

  @override
  final String wireName = r'SyncStatus';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncStatus object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'has_replica';
    yield serializers.serialize(
      object.hasReplica,
      specifiedType: const FullType(bool),
    );
    yield r'record_count';
    yield serializers.serialize(
      object.recordCount,
      specifiedType: const FullType(int),
    );
    yield r'last_push_at';
    yield object.lastPushAt == null ? null : serializers.serialize(
      object.lastPushAt,
      specifiedType: const FullType.nullable(DateTime),
    );
    yield r'syncing_devices_30d';
    yield serializers.serialize(
      object.syncingDevices30d,
      specifiedType: const FullType(int),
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
    SyncStatus object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncStatusBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'has_replica':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.hasReplica = valueDes;
          break;
        case r'record_count':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.recordCount = valueDes;
          break;
        case r'last_push_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.lastPushAt = valueDes;
          break;
        case r'syncing_devices_30d':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.syncingDevices30d = valueDes;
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
  SyncStatus deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SyncStatusBuilder();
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


