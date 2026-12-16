//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/space_expense_share.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_expense.g.dart';

/// SpaceExpense
///
/// Properties:
/// * [id] 
/// * [description] 
/// * [total] 
/// * [paidByMemberId] 
/// * [createdByMemberId] 
/// * [occurredAt] 
/// * [splitType] 
/// * [shares] 
@BuiltValue()
abstract class SpaceExpense implements Built<SpaceExpense, SpaceExpenseBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'description')
  String get description;

  @BuiltValueField(wireName: r'total')
  Money get total;

  @BuiltValueField(wireName: r'paid_by_member_id')
  String get paidByMemberId;

  @BuiltValueField(wireName: r'created_by_member_id')
  String get createdByMemberId;

  @BuiltValueField(wireName: r'occurred_at')
  DateTime get occurredAt;

  @BuiltValueField(wireName: r'split_type')
  SpaceExpenseSplitTypeEnum get splitType;
  // enum splitTypeEnum {  equal,  exact,  percent,  };

  @BuiltValueField(wireName: r'shares')
  BuiltList<SpaceExpenseShare> get shares;

  SpaceExpense._();

  factory SpaceExpense([void updates(SpaceExpenseBuilder b)]) = _$SpaceExpense;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceExpenseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceExpense> get serializer => _$SpaceExpenseSerializer();
}

class _$SpaceExpenseSerializer implements PrimitiveSerializer<SpaceExpense> {
  @override
  final Iterable<Type> types = const [SpaceExpense, _$SpaceExpense];

  @override
  final String wireName = r'SpaceExpense';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceExpense object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'description';
    yield serializers.serialize(
      object.description,
      specifiedType: const FullType(String),
    );
    yield r'total';
    yield serializers.serialize(
      object.total,
      specifiedType: const FullType(Money),
    );
    yield r'paid_by_member_id';
    yield serializers.serialize(
      object.paidByMemberId,
      specifiedType: const FullType(String),
    );
    yield r'created_by_member_id';
    yield serializers.serialize(
      object.createdByMemberId,
      specifiedType: const FullType(String),
    );
    yield r'occurred_at';
    yield serializers.serialize(
      object.occurredAt,
      specifiedType: const FullType(DateTime),
    );
    yield r'split_type';
    yield serializers.serialize(
      object.splitType,
      specifiedType: const FullType(SpaceExpenseSplitTypeEnum),
    );
    yield r'shares';
    yield serializers.serialize(
      object.shares,
      specifiedType: const FullType(BuiltList, [FullType(SpaceExpenseShare)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceExpense object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceExpenseBuilder result,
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
        case r'description':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.description = valueDes;
          break;
        case r'total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Money),
          ) as Money;
          result.total.replace(valueDes);
          break;
        case r'paid_by_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.paidByMemberId = valueDes;
          break;
        case r'created_by_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.createdByMemberId = valueDes;
          break;
        case r'occurred_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.occurredAt = valueDes;
          break;
        case r'split_type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SpaceExpenseSplitTypeEnum),
          ) as SpaceExpenseSplitTypeEnum;
          result.splitType = valueDes;
          break;
        case r'shares':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SpaceExpenseShare)]),
          ) as BuiltList<SpaceExpenseShare>;
          result.shares.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceExpense deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceExpenseBuilder();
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


class SpaceExpenseSplitTypeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'equal')
  static const SpaceExpenseSplitTypeEnum equal = _$spaceExpenseSplitTypeEnum_equal;
  @BuiltValueEnumConst(wireName: r'exact')
  static const SpaceExpenseSplitTypeEnum exact = _$spaceExpenseSplitTypeEnum_exact;
  @BuiltValueEnumConst(wireName: r'percent')
  static const SpaceExpenseSplitTypeEnum percent = _$spaceExpenseSplitTypeEnum_percent;

  static Serializer<SpaceExpenseSplitTypeEnum> get serializer => _$spaceExpenseSplitTypeEnumSerializer;

  const SpaceExpenseSplitTypeEnum._(String name): super(name);

  static BuiltSet<SpaceExpenseSplitTypeEnum> get values => _$spaceExpenseSplitTypeEnumValues;
  static SpaceExpenseSplitTypeEnum valueOf(String name) => _$spaceExpenseSplitTypeEnumValueOf(name);
}

