//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'template_proposal_provenance.g.dart';

/// TemplateProposalProvenance
///
/// Properties:
/// * [modelId] 
/// * [promptVersion] 
/// * [calibratedConfidenceBp] 
@BuiltValue()
abstract class TemplateProposalProvenance implements Built<TemplateProposalProvenance, TemplateProposalProvenanceBuilder> {
  @BuiltValueField(wireName: r'model_id')
  String get modelId;

  @BuiltValueField(wireName: r'prompt_version')
  String get promptVersion;

  @BuiltValueField(wireName: r'calibrated_confidence_bp')
  int get calibratedConfidenceBp;

  TemplateProposalProvenance._();

  factory TemplateProposalProvenance([void updates(TemplateProposalProvenanceBuilder b)]) = _$TemplateProposalProvenance;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TemplateProposalProvenanceBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TemplateProposalProvenance> get serializer => _$TemplateProposalProvenanceSerializer();
}

class _$TemplateProposalProvenanceSerializer implements PrimitiveSerializer<TemplateProposalProvenance> {
  @override
  final Iterable<Type> types = const [TemplateProposalProvenance, _$TemplateProposalProvenance];

  @override
  final String wireName = r'TemplateProposalProvenance';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TemplateProposalProvenance object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'model_id';
    yield serializers.serialize(
      object.modelId,
      specifiedType: const FullType(String),
    );
    yield r'prompt_version';
    yield serializers.serialize(
      object.promptVersion,
      specifiedType: const FullType(String),
    );
    yield r'calibrated_confidence_bp';
    yield serializers.serialize(
      object.calibratedConfidenceBp,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TemplateProposalProvenance object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TemplateProposalProvenanceBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'model_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.modelId = valueDes;
          break;
        case r'prompt_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.promptVersion = valueDes;
          break;
        case r'calibrated_confidence_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.calibratedConfidenceBp = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TemplateProposalProvenance deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TemplateProposalProvenanceBuilder();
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


