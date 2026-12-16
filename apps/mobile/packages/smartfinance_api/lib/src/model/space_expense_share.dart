//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_expense_share.g.dart';

/// SpaceExpenseShare
///
/// Properties:
/// * [memberId] 
/// * [amountMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
@BuiltValue()
abstract class SpaceExpenseShare implements Built<SpaceExpenseShare, SpaceExpenseShareBuilder> {
  @BuiltValueField(wireName: r'member_id')
  String get memberId;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'amount_minor')
  String get amountMinor;

  SpaceExpenseShare._();

  factory SpaceExpenseShare([void updates(SpaceExpenseShareBuilder b)]) = _$SpaceExpenseShare;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceExpenseShareBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceExpenseShare> get serializer => _$SpaceExpenseShareSerializer();
}

class _$SpaceExpenseShareSerializer implements PrimitiveSerializer<SpaceExpenseShare> {
  @override
  final Iterable<Type> types = const [SpaceExpenseShare, _$SpaceExpenseShare];

  @override
  final String wireName = r'SpaceExpenseShare';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceExpenseShare object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'member_id';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    yield r'amount_minor';
    yield serializers.serialize(
      object.amountMinor,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceExpenseShare object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceExpenseShareBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'member_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.memberId = valueDes;
          break;
        case r'amount_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.amountMinor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceExpenseShare deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceExpenseShareBuilder();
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


