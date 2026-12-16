//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/sync_table.dart';
import 'package:built_value/json_object.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_record.g.dart';

/// SyncRecord
///
/// Properties:
/// * [table] 
/// * [id] - Device-generated UUIDv7
/// * [version] 
/// * [updatedAt] 
/// * [deletedAt] 
/// * [fields] - Allow-listed columns for the table (see specs/016-cloud-sync/data-model.md). Money fields are MinorUnits strings. Unknown keys are rejected.
@BuiltValue(instantiable: false)
abstract class SyncRecord  {
  @BuiltValueField(wireName: r'table')
  SyncTable get table;
  // enum tableEnum {  accounts,  transactions,  transaction_splits,  user_categories,  rules,  budgets,  };

  /// Device-generated UUIDv7
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueField(wireName: r'updated_at')
  DateTime get updatedAt;

  @BuiltValueField(wireName: r'deleted_at')
  DateTime? get deletedAt;

  /// Allow-listed columns for the table (see specs/016-cloud-sync/data-model.md). Money fields are MinorUnits strings. Unknown keys are rejected.
  @BuiltValueField(wireName: r'fields')
  BuiltMap<String, JsonObject?> get fields;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncRecord> get serializer => _$SyncRecordSerializer();
}

class _$SyncRecordSerializer implements PrimitiveSerializer<SyncRecord> {
  @override
  final Iterable<Type> types = const [SyncRecord];

  @override
  final String wireName = r'SyncRecord';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncRecord object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'table';
    yield serializers.serialize(
      object.table,
      specifiedType: const FullType(SyncTable),
    );
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    yield r'updated_at';
    yield serializers.serialize(
      object.updatedAt,
      specifiedType: const FullType(DateTime),
    );
    if (object.deletedAt != null) {
      yield r'deleted_at';
      yield serializers.serialize(
        object.deletedAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
    yield r'fields';
    yield serializers.serialize(
      object.fields,
      specifiedType: const FullType(BuiltMap, [FullType(String), FullType.nullable(JsonObject)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SyncRecord object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  @override
  SyncRecord deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(serialized, specifiedType: FullType($SyncRecord)) as $SyncRecord;
  }
}


/// a concrete implementation of [SyncRecord], since [SyncRecord] is not instantiable
@BuiltValue(instantiable: true)
abstract class $SyncRecord implements SyncRecord, Built<$SyncRecord, $SyncRecordBuilder> {
  $SyncRecord._();

  factory $SyncRecord([void Function($SyncRecordBuilder)? updates]) = _$$SyncRecord;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($SyncRecordBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$SyncRecord> get serializer => _$$SyncRecordSerializer();
}

class _$$SyncRecordSerializer implements PrimitiveSerializer<$SyncRecord> {
  @override
  final Iterable<Type> types = const [$SyncRecord, _$$SyncRecord];

  @override
  final String wireName = r'$SyncRecord';

  @override
  Object serialize(
    Serializers serializers,
    $SyncRecord object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(object, specifiedType: FullType(SyncRecord))!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncRecordBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'table':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SyncTable),
          ) as SyncTable;
          result.table = valueDes;
          break;
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'updated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.updatedAt = valueDes;
          break;
        case r'deleted_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.deletedAt = valueDes;
          break;
        case r'fields':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltMap, [FullType(String), FullType.nullable(JsonObject)]),
          ) as BuiltMap<String, JsonObject?>;
          result.fields.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $SyncRecord deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $SyncRecordBuilder();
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

