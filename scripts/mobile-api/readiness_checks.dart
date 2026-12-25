//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/check_status.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'readiness_checks.g.dart';

/// One entry per dependency. Values never include hostnames or error text.
///
/// Properties:
/// * [database]
/// * [ai]
@BuiltValue()
abstract class ReadinessChecks implements Built<ReadinessChecks, ReadinessChecksBuilder> {
  @BuiltValueField(wireName: r'database')
  CheckStatus get database;
  // enum databaseEnum {  ok,  degraded,  fail,  };

  @BuiltValueField(wireName: r'ai')
  CheckStatus? get ai;
  // enum aiEnum {  ok,  degraded,  fail,  };

  /// Additional dependency checks defined by the OpenAPI schema.
  BuiltMap<String, CheckStatus> get additionalProperties;

  ReadinessChecks._();

  factory ReadinessChecks([void updates(ReadinessChecksBuilder b)]) = _$ReadinessChecks;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ReadinessChecksBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ReadinessChecks> get serializer => _$ReadinessChecksSerializer();
}

class _$ReadinessChecksSerializer implements PrimitiveSerializer<ReadinessChecks> {
  @override
  final Iterable<Type> types = const [ReadinessChecks, _$ReadinessChecks];

  @override
  final String wireName = r'ReadinessChecks';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ReadinessChecks object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'database';
    yield serializers.serialize(
      object.database,
      specifiedType: const FullType(CheckStatus),
    );
    if (object.ai != null) {
      yield r'ai';
      yield serializers.serialize(
        object.ai,
        specifiedType: const FullType(CheckStatus),
      );
    }
    for (final entry in object.additionalProperties.entries) {
      if (entry.key == 'database' || entry.key == 'ai') continue;
      yield entry.key;
      yield serializers.serialize(entry.value, specifiedType: const FullType(CheckStatus));
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ReadinessChecks object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ReadinessChecksBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'database':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CheckStatus),
          ) as CheckStatus;
          result.database = valueDes;
          break;
        case r'ai':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(CheckStatus),
          ) as CheckStatus?;
          if (valueDes == null) continue;
          result.ai = valueDes;
          break;
        default:
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CheckStatus),
          ) as CheckStatus;
          result.additionalProperties[key] = valueDes;
          break;
      }
    }
  }

  @override
  ReadinessChecks deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ReadinessChecksBuilder();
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
