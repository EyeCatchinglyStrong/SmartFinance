//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_member.g.dart';

/// SpaceMember
///
/// Properties:
/// * [id] 
/// * [nickname] - User-chosen display name, envelope-encrypted at rest, never logged.
/// * [role] 
/// * [kind] 
/// * [balanceMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
@BuiltValue()
abstract class SpaceMember implements Built<SpaceMember, SpaceMemberBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  /// User-chosen display name, envelope-encrypted at rest, never logged.
  @BuiltValueField(wireName: r'nickname')
  String get nickname;

  @BuiltValueField(wireName: r'role')
  SpaceMemberRoleEnum get role;
  // enum roleEnum {  owner,  member,  };

  @BuiltValueField(wireName: r'kind')
  SpaceMemberKindEnum get kind;
  // enum kindEnum {  user,  placeholder,  deleted,  };

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'balance_minor')
  String get balanceMinor;

  SpaceMember._();

  factory SpaceMember([void updates(SpaceMemberBuilder b)]) = _$SpaceMember;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceMemberBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceMember> get serializer => _$SpaceMemberSerializer();
}

class _$SpaceMemberSerializer implements PrimitiveSerializer<SpaceMember> {
  @override
  final Iterable<Type> types = const [SpaceMember, _$SpaceMember];

  @override
  final String wireName = r'SpaceMember';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceMember object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'nickname';
    yield serializers.serialize(
      object.nickname,
      specifiedType: const FullType(String),
    );
    yield r'role';
    yield serializers.serialize(
      object.role,
      specifiedType: const FullType(SpaceMemberRoleEnum),
    );
    yield r'kind';
    yield serializers.serialize(
      object.kind,
      specifiedType: const FullType(SpaceMemberKindEnum),
    );
    yield r'balance_minor';
    yield serializers.serialize(
      object.balanceMinor,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceMember object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceMemberBuilder result,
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
        case r'nickname':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.nickname = valueDes;
          break;
        case r'role':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SpaceMemberRoleEnum),
          ) as SpaceMemberRoleEnum;
          result.role = valueDes;
          break;
        case r'kind':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(SpaceMemberKindEnum),
          ) as SpaceMemberKindEnum;
          result.kind = valueDes;
          break;
        case r'balance_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.balanceMinor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceMember deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceMemberBuilder();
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


class SpaceMemberRoleEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'owner')
  static const SpaceMemberRoleEnum owner = _$spaceMemberRoleEnum_owner;
  @BuiltValueEnumConst(wireName: r'member')
  static const SpaceMemberRoleEnum member = _$spaceMemberRoleEnum_member;

  static Serializer<SpaceMemberRoleEnum> get serializer => _$spaceMemberRoleEnumSerializer;

  const SpaceMemberRoleEnum._(String name): super(name);

  static BuiltSet<SpaceMemberRoleEnum> get values => _$spaceMemberRoleEnumValues;
  static SpaceMemberRoleEnum valueOf(String name) => _$spaceMemberRoleEnumValueOf(name);
}

class SpaceMemberKindEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'user')
  static const SpaceMemberKindEnum user = _$spaceMemberKindEnum_user;
  @BuiltValueEnumConst(wireName: r'placeholder')
  static const SpaceMemberKindEnum placeholder = _$spaceMemberKindEnum_placeholder;
  @BuiltValueEnumConst(wireName: r'deleted')
  static const SpaceMemberKindEnum deleted = _$spaceMemberKindEnum_deleted;

  static Serializer<SpaceMemberKindEnum> get serializer => _$spaceMemberKindEnumSerializer;

  const SpaceMemberKindEnum._(String name): super(name);

  static BuiltSet<SpaceMemberKindEnum> get values => _$spaceMemberKindEnumValues;
  static SpaceMemberKindEnum valueOf(String name) => _$spaceMemberKindEnumValueOf(name);
}

