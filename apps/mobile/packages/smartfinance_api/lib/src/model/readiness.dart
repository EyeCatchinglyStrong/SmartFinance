//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/readiness_checks.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'readiness.g.dart';

/// Readiness
///
/// Properties:
/// * [status] 
/// * [checks] 
@BuiltValue()
abstract class Readiness implements Built<Readiness, ReadinessBuilder> {
  @BuiltValueField(wireName: r'status')
  ReadinessStatusEnum get status;
  // enum statusEnum {  ready,  degraded,  not_ready,  };

  @BuiltValueField(wireName: r'checks')
  ReadinessChecks get checks;

  Readiness._();

  factory Readiness([void updates(ReadinessBuilder b)]) = _$Readiness;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ReadinessBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Readiness> get serializer => _$ReadinessSerializer();
}

class _$ReadinessSerializer implements PrimitiveSerializer<Readiness> {
  @override
  final Iterable<Type> types = const [Readiness, _$Readiness];

  @override
  final String wireName = r'Readiness';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Readiness object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(ReadinessStatusEnum),
    );
    yield r'checks';
    yield serializers.serialize(
      object.checks,
      specifiedType: const FullType(ReadinessChecks),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    Readiness object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ReadinessBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ReadinessStatusEnum),
          ) as ReadinessStatusEnum;
          result.status = valueDes;
          break;
        case r'checks':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ReadinessChecks),
          ) as ReadinessChecks;
          result.checks.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Readiness deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ReadinessBuilder();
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


class ReadinessStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'ready')
  static const ReadinessStatusEnum ready = _$readinessStatusEnum_ready;
  @BuiltValueEnumConst(wireName: r'degraded')
  static const ReadinessStatusEnum degraded = _$readinessStatusEnum_degraded;
  @BuiltValueEnumConst(wireName: r'not_ready')
  static const ReadinessStatusEnum notReady = _$readinessStatusEnum_notReady;

  static Serializer<ReadinessStatusEnum> get serializer => _$readinessStatusEnumSerializer;

  const ReadinessStatusEnum._(String name): super(name);

  static BuiltSet<ReadinessStatusEnum> get values => _$readinessStatusEnumValues;
  static ReadinessStatusEnum valueOf(String name) => _$readinessStatusEnumValueOf(name);
}

