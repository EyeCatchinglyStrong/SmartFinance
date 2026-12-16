//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'liveness.g.dart';

/// Liveness
///
/// Properties:
/// * [status] 
@BuiltValue()
abstract class Liveness implements Built<Liveness, LivenessBuilder> {
  @BuiltValueField(wireName: r'status')
  LivenessStatusEnum get status;
  // enum statusEnum {  alive,  };

  Liveness._();

  factory Liveness([void updates(LivenessBuilder b)]) = _$Liveness;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(LivenessBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Liveness> get serializer => _$LivenessSerializer();
}

class _$LivenessSerializer implements PrimitiveSerializer<Liveness> {
  @override
  final Iterable<Type> types = const [Liveness, _$Liveness];

  @override
  final String wireName = r'Liveness';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Liveness object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(LivenessStatusEnum),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    Liveness object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required LivenessBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(LivenessStatusEnum),
          ) as LivenessStatusEnum;
          result.status = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Liveness deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = LivenessBuilder();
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


class LivenessStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'alive')
  static const LivenessStatusEnum alive = _$livenessStatusEnum_alive;

  static Serializer<LivenessStatusEnum> get serializer => _$livenessStatusEnumSerializer;

  const LivenessStatusEnum._(String name): super(name);

  static BuiltSet<LivenessStatusEnum> get values => _$livenessStatusEnumValues;
  static LivenessStatusEnum valueOf(String name) => _$livenessStatusEnumValueOf(name);
}

