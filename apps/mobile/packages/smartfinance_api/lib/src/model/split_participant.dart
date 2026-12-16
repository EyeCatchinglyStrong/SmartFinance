//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'split_participant.g.dart';

/// SplitParticipant
///
/// Properties:
/// * [memberId] 
/// * [amountMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [percentBp] - Basis points; all participants sum to 10000
@BuiltValue()
abstract class SplitParticipant implements Built<SplitParticipant, SplitParticipantBuilder> {
  @BuiltValueField(wireName: r'member_id')
  String get memberId;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'amount_minor')
  String? get amountMinor;

  /// Basis points; all participants sum to 10000
  @BuiltValueField(wireName: r'percent_bp')
  int? get percentBp;

  SplitParticipant._();

  factory SplitParticipant([void updates(SplitParticipantBuilder b)]) = _$SplitParticipant;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SplitParticipantBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SplitParticipant> get serializer => _$SplitParticipantSerializer();
}

class _$SplitParticipantSerializer implements PrimitiveSerializer<SplitParticipant> {
  @override
  final Iterable<Type> types = const [SplitParticipant, _$SplitParticipant];

  @override
  final String wireName = r'SplitParticipant';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SplitParticipant object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'member_id';
    yield serializers.serialize(
      object.memberId,
      specifiedType: const FullType(String),
    );
    if (object.amountMinor != null) {
      yield r'amount_minor';
      yield serializers.serialize(
        object.amountMinor,
        specifiedType: const FullType(String),
      );
    }
    if (object.percentBp != null) {
      yield r'percent_bp';
      yield serializers.serialize(
        object.percentBp,
        specifiedType: const FullType(int),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    SplitParticipant object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SplitParticipantBuilder result,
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
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.amountMinor = valueDes;
          break;
        case r'percent_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.percentBp = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SplitParticipant deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SplitParticipantBuilder();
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


