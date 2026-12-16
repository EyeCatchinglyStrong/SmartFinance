//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_settlement_request.g.dart';

/// CreateSettlementRequest
///
/// Properties:
/// * [fromMemberId] 
/// * [toMemberId] 
/// * [amount] 
/// * [method] 
@BuiltValue()
abstract class CreateSettlementRequest implements Built<CreateSettlementRequest, CreateSettlementRequestBuilder> {
  @BuiltValueField(wireName: r'from_member_id')
  String get fromMemberId;

  @BuiltValueField(wireName: r'to_member_id')
  String get toMemberId;

  @BuiltValueField(wireName: r'amount')
  Money get amount;

  @BuiltValueField(wireName: r'method')
  CreateSettlementRequestMethodEnum? get method;
  // enum methodEnum {  card_to_card,  paya_satna,  cash,  other,  };

  CreateSettlementRequest._();

  factory CreateSettlementRequest([void updates(CreateSettlementRequestBuilder b)]) = _$CreateSettlementRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateSettlementRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateSettlementRequest> get serializer => _$CreateSettlementRequestSerializer();
}

class _$CreateSettlementRequestSerializer implements PrimitiveSerializer<CreateSettlementRequest> {
  @override
  final Iterable<Type> types = const [CreateSettlementRequest, _$CreateSettlementRequest];

  @override
  final String wireName = r'CreateSettlementRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateSettlementRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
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
        specifiedType: const FullType(CreateSettlementRequestMethodEnum),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateSettlementRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CreateSettlementRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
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
            specifiedType: const FullType.nullable(CreateSettlementRequestMethodEnum),
          ) as CreateSettlementRequestMethodEnum?;
          if (valueDes == null) continue;
          result.method = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateSettlementRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateSettlementRequestBuilder();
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


class CreateSettlementRequestMethodEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'card_to_card')
  static const CreateSettlementRequestMethodEnum cardToCard = _$createSettlementRequestMethodEnum_cardToCard;
  @BuiltValueEnumConst(wireName: r'paya_satna')
  static const CreateSettlementRequestMethodEnum payaSatna = _$createSettlementRequestMethodEnum_payaSatna;
  @BuiltValueEnumConst(wireName: r'cash')
  static const CreateSettlementRequestMethodEnum cash = _$createSettlementRequestMethodEnum_cash;
  @BuiltValueEnumConst(wireName: r'other')
  static const CreateSettlementRequestMethodEnum other = _$createSettlementRequestMethodEnum_other;

  static Serializer<CreateSettlementRequestMethodEnum> get serializer => _$createSettlementRequestMethodEnumSerializer;

  const CreateSettlementRequestMethodEnum._(String name): super(name);

  static BuiltSet<CreateSettlementRequestMethodEnum> get values => _$createSettlementRequestMethodEnumValues;
  static CreateSettlementRequestMethodEnum valueOf(String name) => _$createSettlementRequestMethodEnumValueOf(name);
}

