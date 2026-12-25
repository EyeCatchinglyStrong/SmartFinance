//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/voice_label_response_proposals_inner.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'voice_label_response.g.dart';

/// VoiceLabelResponse
///
/// Properties:
/// * [transcript] - What was recognized, scrubbed.
/// * [outcome]
/// * [proposals] - One when matched, several when ambiguous, none otherwise. Best first.
/// * [spokenAmountMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.
/// * [spokenMerchantText]
/// * [level] - Provenance (INV-6): what resolved the row. cache repeats an answer given minutes ago.
/// * [sttModelId] - Speech recognition model and revision. Empty when a transcript was sent.
/// * [modelId]
/// * [promptVersion]
@BuiltValue()
abstract class VoiceLabelResponse implements Built<VoiceLabelResponse, VoiceLabelResponseBuilder> {
  /// What was recognized, scrubbed.
  @BuiltValueField(wireName: r'transcript')
  String get transcript;

  @BuiltValueField(wireName: r'outcome')
  VoiceLabelResponseOutcomeEnum get outcome;
  // enum outcomeEnum {  matched,  ambiguous,  not_found,  not_understood,  };

  /// One when matched, several when ambiguous, none otherwise. Best first.
  @BuiltValueField(wireName: r'proposals')
  BuiltList<VoiceLabelResponseProposalsInner> get proposals;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.
  @BuiltValueField(wireName: r'spoken_amount_minor')
  String? get spokenAmountMinor;

  @BuiltValueField(wireName: r'spoken_merchant_text')
  String? get spokenMerchantText;

  /// Provenance (INV-6): what resolved the row. cache repeats an answer given minutes ago.
  @BuiltValueField(wireName: r'level')
  VoiceLabelResponseLevelEnum? get level;
  // enum levelEnum {  cache,  llm,  dictionary,  retrieval,  none,  };

  /// Speech recognition model and revision. Empty when a transcript was sent.
  @BuiltValueField(wireName: r'stt_model_id')
  String? get sttModelId;

  @BuiltValueField(wireName: r'model_id')
  String? get modelId;

  @BuiltValueField(wireName: r'prompt_version')
  String? get promptVersion;

  VoiceLabelResponse._();

  factory VoiceLabelResponse([void updates(VoiceLabelResponseBuilder b)]) = _$VoiceLabelResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VoiceLabelResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<VoiceLabelResponse> get serializer => _$VoiceLabelResponseSerializer();
}

class _$VoiceLabelResponseSerializer implements PrimitiveSerializer<VoiceLabelResponse> {
  @override
  final Iterable<Type> types = const [VoiceLabelResponse, _$VoiceLabelResponse];

  @override
  final String wireName = r'VoiceLabelResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VoiceLabelResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'transcript';
    yield serializers.serialize(
      object.transcript,
      specifiedType: const FullType(String),
    );
    yield r'outcome';
    yield serializers.serialize(
      object.outcome,
      specifiedType: const FullType(VoiceLabelResponseOutcomeEnum),
    );
    yield r'proposals';
    yield serializers.serialize(
      object.proposals,
      specifiedType: const FullType(BuiltList, [FullType(VoiceLabelResponseProposalsInner)]),
    );
    if (object.spokenAmountMinor != null) {
      yield r'spoken_amount_minor';
      yield serializers.serialize(
        object.spokenAmountMinor,
        specifiedType: const FullType(String),
      );
    }
    if (object.spokenMerchantText != null) {
      yield r'spoken_merchant_text';
      yield serializers.serialize(
        object.spokenMerchantText,
        specifiedType: const FullType(String),
      );
    }
    if (object.level != null) {
      yield r'level';
      yield serializers.serialize(
        object.level,
        specifiedType: const FullType(VoiceLabelResponseLevelEnum),
      );
    }
    if (object.sttModelId != null) {
      yield r'stt_model_id';
      yield serializers.serialize(
        object.sttModelId,
        specifiedType: const FullType(String),
      );
    }
    if (object.modelId != null) {
      yield r'model_id';
      yield serializers.serialize(
        object.modelId,
        specifiedType: const FullType(String),
      );
    }
    if (object.promptVersion != null) {
      yield r'prompt_version';
      yield serializers.serialize(
        object.promptVersion,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    VoiceLabelResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VoiceLabelResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'transcript':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.transcript = valueDes;
          break;
        case r'outcome':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(VoiceLabelResponseOutcomeEnum),
          ) as VoiceLabelResponseOutcomeEnum;
          result.outcome = valueDes;
          break;
        case r'proposals':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(VoiceLabelResponseProposalsInner)]),
          ) as BuiltList<VoiceLabelResponseProposalsInner>;
          result.proposals.replace(valueDes);
          break;
        case r'spoken_amount_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.spokenAmountMinor = valueDes;
          break;
        case r'spoken_merchant_text':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.spokenMerchantText = valueDes;
          break;
        case r'level':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(VoiceLabelResponseLevelEnum),
          ) as VoiceLabelResponseLevelEnum?;
          if (valueDes == null) continue;
          result.level = valueDes;
          break;
        case r'stt_model_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.sttModelId = valueDes;
          break;
        case r'model_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.modelId = valueDes;
          break;
        case r'prompt_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.promptVersion = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VoiceLabelResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VoiceLabelResponseBuilder();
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


class VoiceLabelResponseOutcomeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'matched')
  static const VoiceLabelResponseOutcomeEnum matched = _$voiceLabelResponseOutcomeEnum_matched;
  @BuiltValueEnumConst(wireName: r'ambiguous')
  static const VoiceLabelResponseOutcomeEnum ambiguous = _$voiceLabelResponseOutcomeEnum_ambiguous;
  @BuiltValueEnumConst(wireName: r'not_found')
  static const VoiceLabelResponseOutcomeEnum notFound = _$voiceLabelResponseOutcomeEnum_notFound;
  @BuiltValueEnumConst(wireName: r'not_understood')
  static const VoiceLabelResponseOutcomeEnum notUnderstood = _$voiceLabelResponseOutcomeEnum_notUnderstood;

  static Serializer<VoiceLabelResponseOutcomeEnum> get serializer => _$voiceLabelResponseOutcomeEnumSerializer;

  const VoiceLabelResponseOutcomeEnum._(String name): super(name);

  static BuiltSet<VoiceLabelResponseOutcomeEnum> get values => _$voiceLabelResponseOutcomeEnumValues;
  static VoiceLabelResponseOutcomeEnum valueOf(String name) => _$voiceLabelResponseOutcomeEnumValueOf(name);
}

/// Provenance (INV-6): what resolved the row. cache repeats an answer given minutes ago.
class VoiceLabelResponseLevelEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'cache')
  static const VoiceLabelResponseLevelEnum cache = _$voiceLabelResponseLevelEnum_cache;
  @BuiltValueEnumConst(wireName: r'llm')
  static const VoiceLabelResponseLevelEnum llm = _$voiceLabelResponseLevelEnum_llm;
  @BuiltValueEnumConst(wireName: r'dictionary')
  static const VoiceLabelResponseLevelEnum dictionary = _$voiceLabelResponseLevelEnum_dictionary;
  @BuiltValueEnumConst(wireName: r'retrieval')
  static const VoiceLabelResponseLevelEnum retrieval = _$voiceLabelResponseLevelEnum_retrieval;
  @BuiltValueEnumConst(wireName: r'none')
  static const VoiceLabelResponseLevelEnum none = _$voiceLabelResponseLevelEnum_none;

  static Serializer<VoiceLabelResponseLevelEnum> get serializer => _$voiceLabelResponseLevelEnumSerializer;

  const VoiceLabelResponseLevelEnum._(String name): super(name);

  static BuiltSet<VoiceLabelResponseLevelEnum> get values => _$voiceLabelResponseLevelEnumValues;
  static VoiceLabelResponseLevelEnum valueOf(String name) => _$voiceLabelResponseLevelEnumValueOf(name);
}
