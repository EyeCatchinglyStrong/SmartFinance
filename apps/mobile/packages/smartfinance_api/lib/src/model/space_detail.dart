//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/settlement.dart';
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/space_expense_page.dart';
import 'package:smartfinance_api/src/model/space_member.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_detail.g.dart';

/// SpaceDetail
///
/// Properties:
/// * [id] 
/// * [name] 
/// * [myMemberId] 
/// * [myRole] 
/// * [inviteCode] - Present for the owner only
/// * [inviteExpiresAt] 
/// * [currency] - ISO 4217 alphabetic code.
/// * [totalSpentMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [members] 
/// * [pendingSettlements] 
/// * [expenses] 
@BuiltValue()
abstract class SpaceDetail implements Built<SpaceDetail, SpaceDetailBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'my_member_id')
  String get myMemberId;

  @BuiltValueField(wireName: r'my_role')
  SpaceDetailMyRoleEnum get myRole;
  // enum myRoleEnum {  owner,  member,  };

  /// Present for the owner only
  @BuiltValueField(wireName: r'invite_code')
  String? get inviteCode;

  @BuiltValueField(wireName: r'invite_expires_at')
  DateTime? get inviteExpiresAt;

  /// ISO 4217 alphabetic code.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'total_spent_minor')
  String get totalSpentMinor;

  @BuiltValueField(wireName: r'members')
  BuiltList<SpaceMember> get members;

  @BuiltValueField(wireName: r'pending_settlements')
  BuiltList<Settlement>? get pendingSettlements;

  @BuiltValueField(wireName: r'expenses')
  SpaceExpensePage get expenses;

  SpaceDetail._();

  factory SpaceDetail([void updates(SpaceDetailBuilder b)]) = _$SpaceDetail;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceDetailBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceDetail> get serializer => _$SpaceDetailSerializer();
}

class _$SpaceDetailSerializer implements PrimitiveSerializer<SpaceDetail> {
  @override
  final Iterable<Type> types = const [SpaceDetail, _$SpaceDetail];

  @override
  final String wireName = r'SpaceDetail';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceDetail object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'my_member_id';
    yield serializers.serialize(
      object.myMemberId,
      specifiedType: const FullType(String),
    );
    yield r'my_role';
    yield serializers.serialize(
      object.myRole,
      specifiedType: const FullType(SpaceDetailMyRoleEnum),
    );
    if (object.inviteCode != null) {
      yield r'invite_code';
      yield serializers.serialize(
        object.inviteCode,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.inviteExpiresAt != null) {
      yield r'invite_expires_at';
      yield serializers.serialize(
        object.inviteExpiresAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'total_spent_minor';
    yield serializers.serialize(
      object.totalSpentMinor,
      specifiedType: const FullType(String),
    );
    yield r'members';
    yield serializers.serialize(
      object.members,
      specifiedType: const FullType(BuiltList, [FullType(SpaceMember)]),
    );
    if (object.pendingSettlements != null) {
      yield r'pending_settlements';
      yield serializers.serialize(
        object.pendingSettlements,
        specifiedType: const FullType(BuiltList, [FullType(Settlement)]),
      );
    }
    yield r'expenses';
    yield serializers.serialize(
      object.expenses,
      specifiedType: const FullType(SpaceExpensePage),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceDetail object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceDetailBuilder result,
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
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'my_member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.myMemberId = valueDes;
          break;
        case r'my_role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SpaceDetailMyRoleEnum),
          ) as SpaceDetailMyRoleEnum;
          result.myRole = valueDes;
          break;
        case r'invite_code':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.inviteCode = valueDes;
          break;
        case r'invite_expires_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.inviteExpiresAt = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'total_spent_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.totalSpentMinor = valueDes;
          break;
        case r'members':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SpaceMember)]),
          ) as BuiltList<SpaceMember>;
          result.members.replace(valueDes);
          break;
        case r'pending_settlements':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(Settlement)]),
          ) as BuiltList<Settlement>?;
          if (valueDes == null) continue;
          result.pendingSettlements.replace(valueDes);
          break;
        case r'expenses':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SpaceExpensePage),
          ) as SpaceExpensePage;
          result.expenses.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceDetail deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceDetailBuilder();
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


class SpaceDetailMyRoleEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'owner')
  static const SpaceDetailMyRoleEnum owner = _$spaceDetailMyRoleEnum_owner;
  @BuiltValueEnumConst(wireName: r'member')
  static const SpaceDetailMyRoleEnum member = _$spaceDetailMyRoleEnum_member;

  static Serializer<SpaceDetailMyRoleEnum> get serializer => _$spaceDetailMyRoleEnumSerializer;

  const SpaceDetailMyRoleEnum._(String name): super(name);

  static BuiltSet<SpaceDetailMyRoleEnum> get values => _$spaceDetailMyRoleEnumValues;
  static SpaceDetailMyRoleEnum valueOf(String name) => _$spaceDetailMyRoleEnumValueOf(name);
}

