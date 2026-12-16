//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_push_result.g.dart';

/// SyncPushResult
///
/// Properties:
/// * [id] 
/// * [status] 
/// * [reason] 
/// * [serverSeq] 
@BuiltValue()
abstract class SyncPushResult implements Built<SyncPushResult, SyncPushResultBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'status')
  SyncPushResultStatusEnum get status;
  // enum statusEnum {  applied,  stale,  rejected,  };

  @BuiltValueField(wireName: r'reason')
  SyncPushResultReasonEnum? get reason;
  // enum reasonEnum {  clock_skew,  invalid_fields,  ,  };

  @BuiltValueField(wireName: r'server_seq')
  String? get serverSeq;

  SyncPushResult._();

  factory SyncPushResult([void updates(SyncPushResultBuilder b)]) = _$SyncPushResult;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SyncPushResultBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncPushResult> get serializer => _$SyncPushResultSerializer();
}

class _$SyncPushResultSerializer implements PrimitiveSerializer<SyncPushResult> {
  @override
  final Iterable<Type> types = const [SyncPushResult, _$SyncPushResult];

  @override
  final String wireName = r'SyncPushResult';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncPushResult object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(SyncPushResultStatusEnum),
    );
    if (object.reason != null) {
      yield r'reason';
      yield serializers.serialize(
        object.reason,
        specifiedType: const FullType.nullable(SyncPushResultReasonEnum),
      );
    }
    if (object.serverSeq != null) {
      yield r'server_seq';
      yield serializers.serialize(
        object.serverSeq,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    SyncPushResult object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncPushResultBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SyncPushResultStatusEnum),
          ) as SyncPushResultStatusEnum;
          result.status = valueDes;
          break;
        case r'reason':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(SyncPushResultReasonEnum),
          ) as SyncPushResultReasonEnum?;
          if (valueDes == null) continue;
          result.reason = valueDes;
          break;
        case r'server_seq':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.serverSeq = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SyncPushResult deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SyncPushResultBuilder();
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


class SyncPushResultStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'applied')
  static const SyncPushResultStatusEnum applied = _$syncPushResultStatusEnum_applied;
  @BuiltValueEnumConst(wireName: r'stale')
  static const SyncPushResultStatusEnum stale = _$syncPushResultStatusEnum_stale;
  @BuiltValueEnumConst(wireName: r'rejected')
  static const SyncPushResultStatusEnum rejected = _$syncPushResultStatusEnum_rejected;

  static Serializer<SyncPushResultStatusEnum> get serializer => _$syncPushResultStatusEnumSerializer;

  const SyncPushResultStatusEnum._(String name): super(name);

  static BuiltSet<SyncPushResultStatusEnum> get values => _$syncPushResultStatusEnumValues;
  static SyncPushResultStatusEnum valueOf(String name) => _$syncPushResultStatusEnumValueOf(name);
}

class SyncPushResultReasonEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'clock_skew')
  static const SyncPushResultReasonEnum clockSkew = _$syncPushResultReasonEnum_clockSkew;
  @BuiltValueEnumConst(wireName: r'invalid_fields')
  static const SyncPushResultReasonEnum invalidFields = _$syncPushResultReasonEnum_invalidFields;

  static Serializer<SyncPushResultReasonEnum> get serializer => _$syncPushResultReasonEnumSerializer;

  const SyncPushResultReasonEnum._(String name): super(name);

  static BuiltSet<SyncPushResultReasonEnum> get values => _$syncPushResultReasonEnumValues;
  static SyncPushResultReasonEnum valueOf(String name) => _$syncPushResultReasonEnumValueOf(name);
}

