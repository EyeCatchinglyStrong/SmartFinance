//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/sync_record.dart';
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/sync_table.dart';
import 'package:built_value/json_object.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_pulled_record.g.dart';

/// SyncPulledRecord
///
/// Properties:
/// * [table] 
/// * [id] - Device-generated UUIDv7
/// * [version] 
/// * [updatedAt] 
/// * [deletedAt] 
/// * [fields] - Allow-listed columns for the table (see specs/016-cloud-sync/data-model.md). Money fields are MinorUnits strings. Unknown keys are rejected.
/// * [serverSeq] 
@BuiltValue()
abstract class SyncPulledRecord implements SyncRecord, Built<SyncPulledRecord, SyncPulledRecordBuilder> {
  @BuiltValueField(wireName: r'server_seq')
  String get serverSeq;

  SyncPulledRecord._();

  factory SyncPulledRecord([void updates(SyncPulledRecordBuilder b)]) = _$SyncPulledRecord;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SyncPulledRecordBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncPulledRecord> get serializer => _$SyncPulledRecordSerializer();
}

class _$SyncPulledRecordSerializer implements PrimitiveSerializer<SyncPulledRecord> {
  @override
  final Iterable<Type> types = const [SyncPulledRecord, _$SyncPulledRecord];

  @override
  final String wireName = r'SyncPulledRecord';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncPulledRecord object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.deletedAt != null) {
      yield r'deleted_at';
      yield serializers.serialize(
        object.deletedAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
    yield r'server_seq';
    yield serializers.serialize(
      object.serverSeq,
      specifiedType: const FullType(String),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'fields';
    yield serializers.serialize(
      object.fields,
      specifiedType: const FullType(BuiltMap, [FullType(String), FullType.nullable(JsonObject)]),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    yield r'table';
    yield serializers.serialize(
      object.table,
      specifiedType: const FullType(SyncTable),
    );
    yield r'updated_at';
    yield serializers.serialize(
      object.updatedAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SyncPulledRecord object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncPulledRecordBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'deleted_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.deletedAt = valueDes;
          break;
        case r'server_seq':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.serverSeq = valueDes;
          break;
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'fields':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltMap, [FullType(String), FullType.nullable(JsonObject)]),
          ) as BuiltMap<String, JsonObject?>;
          result.fields.replace(valueDes);
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'table':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SyncTable),
          ) as SyncTable;
          result.table = valueDes;
          break;
        case r'updated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.updatedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SyncPulledRecord deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SyncPulledRecordBuilder();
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


