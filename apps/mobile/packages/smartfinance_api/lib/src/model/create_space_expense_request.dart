//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/split_participant.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_space_expense_request.g.dart';

/// CreateSpaceExpenseRequest
///
/// Properties:
/// * [description] 
/// * [total] 
/// * [paidByMemberId] 
/// * [occurredAt] 
/// * [splitType] 
/// * [participants] 
@BuiltValue()
abstract class CreateSpaceExpenseRequest implements Built<CreateSpaceExpenseRequest, CreateSpaceExpenseRequestBuilder> {
  @BuiltValueField(wireName: r'description')
  String get description;

  @BuiltValueField(wireName: r'total')
  Money get total;

  @BuiltValueField(wireName: r'paid_by_member_id')
  String get paidByMemberId;

  @BuiltValueField(wireName: r'occurred_at')
  DateTime get occurredAt;

  @BuiltValueField(wireName: r'split_type')
  CreateSpaceExpenseRequestSplitTypeEnum get splitType;
  // enum splitTypeEnum {  equal,  exact,  percent,  };

  @BuiltValueField(wireName: r'participants')
  BuiltList<SplitParticipant> get participants;

  CreateSpaceExpenseRequest._();

  factory CreateSpaceExpenseRequest([void updates(CreateSpaceExpenseRequestBuilder b)]) = _$CreateSpaceExpenseRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateSpaceExpenseRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateSpaceExpenseRequest> get serializer => _$CreateSpaceExpenseRequestSerializer();
}

class _$CreateSpaceExpenseRequestSerializer implements PrimitiveSerializer<CreateSpaceExpenseRequest> {
  @override
  final Iterable<Type> types = const [CreateSpaceExpenseRequest, _$CreateSpaceExpenseRequest];

  @override
  final String wireName = r'CreateSpaceExpenseRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateSpaceExpenseRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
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
    yield r'occurred_at';
    yield serializers.serialize(
      object.occurredAt,
      specifiedType: const FullType(DateTime),
    );
    yield r'split_type';
    yield serializers.serialize(
      object.splitType,
      specifiedType: const FullType(CreateSpaceExpenseRequestSplitTypeEnum),
    );
    yield r'participants';
    yield serializers.serialize(
      object.participants,
      specifiedType: const FullType(BuiltList, [FullType(SplitParticipant)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateSpaceExpenseRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CreateSpaceExpenseRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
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
            specifiedType: const FullType(CreateSpaceExpenseRequestSplitTypeEnum),
          ) as CreateSpaceExpenseRequestSplitTypeEnum;
          result.splitType = valueDes;
          break;
        case r'participants':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SplitParticipant)]),
          ) as BuiltList<SplitParticipant>;
          result.participants.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateSpaceExpenseRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateSpaceExpenseRequestBuilder();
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


class CreateSpaceExpenseRequestSplitTypeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'equal')
  static const CreateSpaceExpenseRequestSplitTypeEnum equal = _$createSpaceExpenseRequestSplitTypeEnum_equal;
  @BuiltValueEnumConst(wireName: r'exact')
  static const CreateSpaceExpenseRequestSplitTypeEnum exact = _$createSpaceExpenseRequestSplitTypeEnum_exact;
  @BuiltValueEnumConst(wireName: r'percent')
  static const CreateSpaceExpenseRequestSplitTypeEnum percent = _$createSpaceExpenseRequestSplitTypeEnum_percent;

  static Serializer<CreateSpaceExpenseRequestSplitTypeEnum> get serializer => _$createSpaceExpenseRequestSplitTypeEnumSerializer;

  const CreateSpaceExpenseRequestSplitTypeEnum._(String name): super(name);

  static BuiltSet<CreateSpaceExpenseRequestSplitTypeEnum> get values => _$createSpaceExpenseRequestSplitTypeEnumValues;
  static CreateSpaceExpenseRequestSplitTypeEnum valueOf(String name) => _$createSpaceExpenseRequestSplitTypeEnumValueOf(name);
}

