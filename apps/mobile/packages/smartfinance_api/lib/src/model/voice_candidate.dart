//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'voice_candidate.g.dart';

/// VoiceCandidate
///
/// Properties:
/// * [rowId] - Opaque device-side id, echoed back on a proposal.
/// * [amountMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.
/// * [currency] - ISO 4217 alphabetic code.
/// * [direction]
/// * [occurredAt]
/// * [merchantDisplay] - Empty when the row is unlabelled.
/// * [categoryId]
/// * [note] - Short description the device already shows, from the parsed template rather than the raw message. Often the only clue an unlabelled row carries.
/// * [labelSource] - Who last set this row's label. A row the user labelled is never replaced silently.
@BuiltValue()
abstract class VoiceCandidate implements Built<VoiceCandidate, VoiceCandidateBuilder> {
  /// Opaque device-side id, echoed back on a proposal.
  @BuiltValueField(wireName: r'row_id')
  String get rowId;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.
  @BuiltValueField(wireName: r'amount_minor')
  String get amountMinor;

  /// ISO 4217 alphabetic code.
  @BuiltValueField(wireName: r'currency')
  String get currency;

  @BuiltValueField(wireName: r'direction')
  VoiceCandidateDirectionEnum? get direction;
  // enum directionEnum {  debit,  credit,  };

  @BuiltValueField(wireName: r'occurred_at')
  DateTime get occurredAt;

  /// Empty when the row is unlabelled.
  @BuiltValueField(wireName: r'merchant_display')
  String? get merchantDisplay;

  @BuiltValueField(wireName: r'category_id')
  String? get categoryId;

  /// Short description the device already shows, from the parsed template rather than the raw message. Often the only clue an unlabelled row carries.
  @BuiltValueField(wireName: r'note')
  String? get note;

  /// Who last set this row's label. A row the user labelled is never replaced silently.
  @BuiltValueField(wireName: r'label_source')
  VoiceCandidateLabelSourceEnum get labelSource;
  // enum labelSourceEnum {  none,  ai,  user,  };

  VoiceCandidate._();

  factory VoiceCandidate([void updates(VoiceCandidateBuilder b)]) = _$VoiceCandidate;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VoiceCandidateBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<VoiceCandidate> get serializer => _$VoiceCandidateSerializer();
}

class _$VoiceCandidateSerializer implements PrimitiveSerializer<VoiceCandidate> {
  @override
  final Iterable<Type> types = const [VoiceCandidate, _$VoiceCandidate];

  @override
  final String wireName = r'VoiceCandidate';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VoiceCandidate object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'row_id';
    yield serializers.serialize(
      object.rowId,
      specifiedType: const FullType(String),
    );
    yield r'amount_minor';
    yield serializers.serialize(
      object.amountMinor,
      specifiedType: const FullType(String),
    );
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    if (object.direction != null) {
      yield r'direction';
      yield serializers.serialize(
        object.direction,
        specifiedType: const FullType(VoiceCandidateDirectionEnum),
      );
    }
    yield r'occurred_at';
    yield serializers.serialize(
      object.occurredAt,
      specifiedType: const FullType(DateTime),
    );
    if (object.merchantDisplay != null) {
      yield r'merchant_display';
      yield serializers.serialize(
        object.merchantDisplay,
        specifiedType: const FullType(String),
      );
    }
    if (object.categoryId != null) {
      yield r'category_id';
      yield serializers.serialize(
        object.categoryId,
        specifiedType: const FullType(String),
      );
    }
    if (object.note != null) {
      yield r'note';
      yield serializers.serialize(
        object.note,
        specifiedType: const FullType(String),
      );
    }
    yield r'label_source';
    yield serializers.serialize(
      object.labelSource,
      specifiedType: const FullType(VoiceCandidateLabelSourceEnum),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    VoiceCandidate object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VoiceCandidateBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'row_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.rowId = valueDes;
          break;
        case r'amount_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.amountMinor = valueDes;
          break;
        case r'currency':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.currency = valueDes;
          break;
        case r'direction':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(VoiceCandidateDirectionEnum),
          ) as VoiceCandidateDirectionEnum?;
          if (valueDes == null) continue;
          result.direction = valueDes;
          break;
        case r'occurred_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.occurredAt = valueDes;
          break;
        case r'merchant_display':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.merchantDisplay = valueDes;
          break;
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'note':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.note = valueDes;
          break;
        case r'label_source':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(VoiceCandidateLabelSourceEnum),
          ) as VoiceCandidateLabelSourceEnum;
          result.labelSource = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VoiceCandidate deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VoiceCandidateBuilder();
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


class VoiceCandidateDirectionEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'debit')
  static const VoiceCandidateDirectionEnum debit = _$voiceCandidateDirectionEnum_debit;
  @BuiltValueEnumConst(wireName: r'credit')
  static const VoiceCandidateDirectionEnum credit = _$voiceCandidateDirectionEnum_credit;

  static Serializer<VoiceCandidateDirectionEnum> get serializer => _$voiceCandidateDirectionEnumSerializer;

  const VoiceCandidateDirectionEnum._(String name): super(name);

  static BuiltSet<VoiceCandidateDirectionEnum> get values => _$voiceCandidateDirectionEnumValues;
  static VoiceCandidateDirectionEnum valueOf(String name) => _$voiceCandidateDirectionEnumValueOf(name);
}

/// Who last set this row's label. A row the user labelled is never replaced silently.
class VoiceCandidateLabelSourceEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'none')
  static const VoiceCandidateLabelSourceEnum none = _$voiceCandidateLabelSourceEnum_none;
  @BuiltValueEnumConst(wireName: r'ai')
  static const VoiceCandidateLabelSourceEnum ai = _$voiceCandidateLabelSourceEnum_ai;
  @BuiltValueEnumConst(wireName: r'user')
  static const VoiceCandidateLabelSourceEnum user = _$voiceCandidateLabelSourceEnum_user;

  static Serializer<VoiceCandidateLabelSourceEnum> get serializer => _$voiceCandidateLabelSourceEnumSerializer;

  const VoiceCandidateLabelSourceEnum._(String name): super(name);

  static BuiltSet<VoiceCandidateLabelSourceEnum> get values => _$voiceCandidateLabelSourceEnumValues;
  static VoiceCandidateLabelSourceEnum valueOf(String name) => _$voiceCandidateLabelSourceEnumValueOf(name);
}
