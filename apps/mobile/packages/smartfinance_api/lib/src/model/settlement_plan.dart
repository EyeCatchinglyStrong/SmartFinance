//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/settlement_transfer.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'settlement_plan.g.dart';

/// SettlementPlan
///
/// Properties:
/// * [transfers] 
@BuiltValue()
abstract class SettlementPlan implements Built<SettlementPlan, SettlementPlanBuilder> {
  @BuiltValueField(wireName: r'transfers')
  BuiltList<SettlementTransfer> get transfers;

  SettlementPlan._();

  factory SettlementPlan([void updates(SettlementPlanBuilder b)]) = _$SettlementPlan;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SettlementPlanBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SettlementPlan> get serializer => _$SettlementPlanSerializer();
}

class _$SettlementPlanSerializer implements PrimitiveSerializer<SettlementPlan> {
  @override
  final Iterable<Type> types = const [SettlementPlan, _$SettlementPlan];

  @override
  final String wireName = r'SettlementPlan';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SettlementPlan object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'transfers';
    yield serializers.serialize(
      object.transfers,
      specifiedType: const FullType(BuiltList, [FullType(SettlementTransfer)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SettlementPlan object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SettlementPlanBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'transfers':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SettlementTransfer)]),
          ) as BuiltList<SettlementTransfer>;
          result.transfers.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SettlementPlan deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SettlementPlanBuilder();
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


