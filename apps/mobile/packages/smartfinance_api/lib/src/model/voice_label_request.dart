//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/voice_candidate.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'voice_label_request.g.dart';

/// VoiceLabelRequest
///
/// Properties:
/// * [transcript] - A phrase the device already has as text. Sent instead of audio.
/// * [locale]
/// * [candidates] - The device's own shortlist, scrubbed; no raw message text, no account or card number, no IBAN, no person name. Order is not significant.
/// * [taxonomyVersion]
/// * [now] - The device's clock, so «دیروز» resolves against the user's day.
@BuiltValue()
abstract class VoiceLabelRequest implements Built<VoiceLabelRequest, VoiceLabelRequestBuilder> {
  /// A phrase the device already has as text. Sent instead of audio.
  @BuiltValueField(wireName: r'transcript')
  String? get transcript;

  @BuiltValueField(wireName: r'locale')
  VoiceLabelRequestLocaleEnum? get locale;
  // enum localeEnum {  fa,  en,  };

  /// The device's own shortlist, scrubbed; no raw message text, no account or card number, no IBAN, no person name. Order is not significant.
  @BuiltValueField(wireName: r'candidates')
  BuiltList<VoiceCandidate> get candidates;

  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  /// The device's clock, so «دیروز» resolves against the user's day.
  @BuiltValueField(wireName: r'now')
  DateTime? get now;

  VoiceLabelRequest._();

  factory VoiceLabelRequest([void updates(VoiceLabelRequestBuilder b)]) = _$VoiceLabelRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VoiceLabelRequestBuilder b) => b
      ..locale = VoiceLabelRequestLocaleEnum.valueOf('fa');

  @BuiltValueSerializer(custom: true)
  static Serializer<VoiceLabelRequest> get serializer => _$VoiceLabelRequestSerializer();
}

class _$VoiceLabelRequestSerializer implements PrimitiveSerializer<VoiceLabelRequest> {
  @override
  final Iterable<Type> types = const [VoiceLabelRequest, _$VoiceLabelRequest];

  @override
  final String wireName = r'VoiceLabelRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VoiceLabelRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.transcript != null) {
      yield r'transcript';
      yield serializers.serialize(
        object.transcript,
        specifiedType: const FullType(String),
      );
    }
    if (object.locale != null) {
      yield r'locale';
      yield serializers.serialize(
        object.locale,
        specifiedType: const FullType(VoiceLabelRequestLocaleEnum),
      );
    }
    yield r'candidates';
    yield serializers.serialize(
      object.candidates,
      specifiedType: const FullType(BuiltList, [FullType(VoiceCandidate)]),
    );
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
    if (object.now != null) {
      yield r'now';
      yield serializers.serialize(
        object.now,
        specifiedType: const FullType(DateTime),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    VoiceLabelRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VoiceLabelRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'transcript':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.transcript = valueDes;
          break;
        case r'locale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(VoiceLabelRequestLocaleEnum),
          ) as VoiceLabelRequestLocaleEnum?;
          if (valueDes == null) continue;
          result.locale = valueDes;
          break;
        case r'candidates':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(VoiceCandidate)]),
          ) as BuiltList<VoiceCandidate>;
          result.candidates.replace(valueDes);
          break;
        case r'taxonomy_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.taxonomyVersion = valueDes;
          break;
        case r'now':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.now = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VoiceLabelRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VoiceLabelRequestBuilder();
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


class VoiceLabelRequestLocaleEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'fa')
  static const VoiceLabelRequestLocaleEnum fa = _$voiceLabelRequestLocaleEnum_fa;
  @BuiltValueEnumConst(wireName: r'en')
  static const VoiceLabelRequestLocaleEnum en = _$voiceLabelRequestLocaleEnum_en;

  static Serializer<VoiceLabelRequestLocaleEnum> get serializer => _$voiceLabelRequestLocaleEnumSerializer;

  const VoiceLabelRequestLocaleEnum._(String name): super(name);

  static BuiltSet<VoiceLabelRequestLocaleEnum> get values => _$voiceLabelRequestLocaleEnumValues;
  static VoiceLabelRequestLocaleEnum valueOf(String name) => _$voiceLabelRequestLocaleEnumValueOf(name);
}
