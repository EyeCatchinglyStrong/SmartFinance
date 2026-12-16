//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'settlement.g.dart';

/// Settlement
///
/// Properties:
/// * [id] 
/// * [fromMemberId] 
/// * [toMemberId] 
/// * [amount] 
/// * [method] 
/// * [status] 
/// * [createdAt] 
/// * [confirmedAt] 
@BuiltValue()
abstract class Settlement implements Built<Settlement, SettlementBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'from_member_id')
  String get fromMemberId;

  @BuiltValueField(wireName: r'to_member_id')
  String get toMemberId;

  @BuiltValueField(wireName: r'amount')
  Money get amount;

  @BuiltValueField(wireName: r'method')
  SettlementMethodEnum? get method;
  // enum methodEnum {  card_to_card,  paya_satna,  cash,  other,  ,  };

  @BuiltValueField(wireName: r'status')
  SettlementStatusEnum get status;
  // enum statusEnum {  pending,  confirmed,  cancelled,  };

  @BuiltValueField(wireName: r'created_at')
  DateTime get createdAt;

  @BuiltValueField(wireName: r'confirmed_at')
  DateTime? get confirmedAt;

  Settlement._();

  factory Settlement([void updates(SettlementBuilder b)]) = _$Settlement;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SettlementBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<Settlement> get serializer => _$SettlementSerializer();
}

class _$SettlementSerializer implements PrimitiveSerializer<Settlement> {
  @override
  final Iterable<Type> types = const [Settlement, _$Settlement];

  @override
  final String wireName = r'Settlement';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Settlement object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'from_member_id';
    yield serializers.serialize(
      object.fromMemberId,
      specifiedType: const FullType(String),
    );
    yield r'to_member_id';
    yield serializers.serialize(
      object.toMemberId,
      specifiedType: const FullType(String),
    );
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(Money),
    );
    if (object.method != null) {
      yield r'method';
      yield serializers.serialize(
        object.method,
        specifiedType: const FullType.nullable(SettlementMethodEnum),
      );
    }
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(SettlementStatusEnum),
    );
    yield r'created_at';
    yield serializers.serialize(
      object.createdAt,
      specifiedType: const FullType(DateTime),
    );
    if (object.confirmedAt != null) {
      yield r'confirmed_at';
      yield serializers.serialize(
        object.confirmedAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    Settlement object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SettlementBuilder result,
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
        case r'from_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.fromMemberId = valueDes;
          break;
        case r'to_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.toMemberId = valueDes;
          break;
        case r'amount':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Money),
          ) as Money;
          result.amount.replace(valueDes);
          break;
        case r'method':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(SettlementMethodEnum),
          ) as SettlementMethodEnum?;
          if (valueDes == null) continue;
          result.method = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SettlementStatusEnum),
          ) as SettlementStatusEnum;
          result.status = valueDes;
          break;
        case r'created_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.createdAt = valueDes;
          break;
        case r'confirmed_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.confirmedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  Settlement deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SettlementBuilder();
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


class SettlementMethodEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'card_to_card')
  static const SettlementMethodEnum cardToCard = _$settlementMethodEnum_cardToCard;
  @BuiltValueEnumConst(wireName: r'paya_satna')
  static const SettlementMethodEnum payaSatna = _$settlementMethodEnum_payaSatna;
  @BuiltValueEnumConst(wireName: r'cash')
  static const SettlementMethodEnum cash = _$settlementMethodEnum_cash;
  @BuiltValueEnumConst(wireName: r'other')
  static const SettlementMethodEnum other = _$settlementMethodEnum_other;

  static Serializer<SettlementMethodEnum> get serializer => _$settlementMethodEnumSerializer;

  const SettlementMethodEnum._(String name): super(name);

  static BuiltSet<SettlementMethodEnum> get values => _$settlementMethodEnumValues;
  static SettlementMethodEnum valueOf(String name) => _$settlementMethodEnumValueOf(name);
}

class SettlementStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'pending')
  static const SettlementStatusEnum pending = _$settlementStatusEnum_pending;
  @BuiltValueEnumConst(wireName: r'confirmed')
  static const SettlementStatusEnum confirmed = _$settlementStatusEnum_confirmed;
  @BuiltValueEnumConst(wireName: r'cancelled')
  static const SettlementStatusEnum cancelled = _$settlementStatusEnum_cancelled;

  static Serializer<SettlementStatusEnum> get serializer => _$settlementStatusEnumSerializer;

  const SettlementStatusEnum._(String name): super(name);

  static BuiltSet<SettlementStatusEnum> get values => _$settlementStatusEnumValues;
  static SettlementStatusEnum valueOf(String name) => _$settlementStatusEnumValueOf(name);
}

