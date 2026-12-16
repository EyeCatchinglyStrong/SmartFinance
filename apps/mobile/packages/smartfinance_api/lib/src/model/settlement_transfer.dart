//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'settlement_transfer.g.dart';

/// SettlementTransfer
///
/// Properties:
/// * [fromMemberId] 
/// * [toMemberId] 
/// * [amountMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
@BuiltValue()
abstract class SettlementTransfer implements Built<SettlementTransfer, SettlementTransferBuilder> {
  @BuiltValueField(wireName: r'from_member_id')
  String get fromMemberId;

  @BuiltValueField(wireName: r'to_member_id')
  String get toMemberId;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'amount_minor')
  String get amountMinor;

  SettlementTransfer._();

  factory SettlementTransfer([void updates(SettlementTransferBuilder b)]) = _$SettlementTransfer;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SettlementTransferBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SettlementTransfer> get serializer => _$SettlementTransferSerializer();
}

class _$SettlementTransferSerializer implements PrimitiveSerializer<SettlementTransfer> {
  @override
  final Iterable<Type> types = const [SettlementTransfer, _$SettlementTransfer];

  @override
  final String wireName = r'SettlementTransfer';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SettlementTransfer object, {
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
    yield r'amount_minor';
    yield serializers.serialize(
      object.amountMinor,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SettlementTransfer object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SettlementTransferBuilder result,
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
  SettlementTransfer deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SettlementTransferBuilder();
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


