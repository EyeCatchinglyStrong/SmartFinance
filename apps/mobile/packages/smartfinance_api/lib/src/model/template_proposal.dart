//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/template_proposal_provenance.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'template_proposal.g.dart';

/// TemplateProposal
///
/// Properties:
/// * [id] 
/// * [bankId] 
/// * [baseTemplateId] 
/// * [currentPattern] 
/// * [proposedPattern] 
/// * [clusterDevices] 
/// * [status] 
/// * [provenance] 
/// * [createdAt] 
@BuiltValue()
abstract class TemplateProposal implements Built<TemplateProposal, TemplateProposalBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'bank_id')
  String get bankId;

  @BuiltValueField(wireName: r'base_template_id')
  String? get baseTemplateId;

  @BuiltValueField(wireName: r'current_pattern')
  String? get currentPattern;

  @BuiltValueField(wireName: r'proposed_pattern')
  String get proposedPattern;

  @BuiltValueField(wireName: r'cluster_devices')
  int get clusterDevices;

  @BuiltValueField(wireName: r'status')
  TemplateProposalStatusEnum get status;
  // enum statusEnum {  open,  drafted,  rejected,  };

  @BuiltValueField(wireName: r'provenance')
  TemplateProposalProvenance get provenance;

  @BuiltValueField(wireName: r'created_at')
  DateTime get createdAt;

  TemplateProposal._();

  factory TemplateProposal([void updates(TemplateProposalBuilder b)]) = _$TemplateProposal;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TemplateProposalBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TemplateProposal> get serializer => _$TemplateProposalSerializer();
}

class _$TemplateProposalSerializer implements PrimitiveSerializer<TemplateProposal> {
  @override
  final Iterable<Type> types = const [TemplateProposal, _$TemplateProposal];

  @override
  final String wireName = r'TemplateProposal';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TemplateProposal object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'bank_id';
    yield serializers.serialize(
      object.bankId,
      specifiedType: const FullType(String),
    );
    if (object.baseTemplateId != null) {
      yield r'base_template_id';
      yield serializers.serialize(
        object.baseTemplateId,
        specifiedType: const FullType.nullable(String),
      );
    }
    if (object.currentPattern != null) {
      yield r'current_pattern';
      yield serializers.serialize(
        object.currentPattern,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'proposed_pattern';
    yield serializers.serialize(
      object.proposedPattern,
      specifiedType: const FullType(String),
    );
    yield r'cluster_devices';
    yield serializers.serialize(
      object.clusterDevices,
      specifiedType: const FullType(int),
    );
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(TemplateProposalStatusEnum),
    );
    yield r'provenance';
    yield serializers.serialize(
      object.provenance,
      specifiedType: const FullType(TemplateProposalProvenance),
    );
    yield r'created_at';
    yield serializers.serialize(
      object.createdAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TemplateProposal object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TemplateProposalBuilder result,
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
        case r'bank_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.bankId = valueDes;
          break;
        case r'base_template_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.baseTemplateId = valueDes;
          break;
        case r'current_pattern':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.currentPattern = valueDes;
          break;
        case r'proposed_pattern':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.proposedPattern = valueDes;
          break;
        case r'cluster_devices':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.clusterDevices = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(TemplateProposalStatusEnum),
          ) as TemplateProposalStatusEnum;
          result.status = valueDes;
          break;
        case r'provenance':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(TemplateProposalProvenance),
          ) as TemplateProposalProvenance;
          result.provenance.replace(valueDes);
          break;
        case r'created_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.createdAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TemplateProposal deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TemplateProposalBuilder();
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


class TemplateProposalStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'open')
  static const TemplateProposalStatusEnum open = _$templateProposalStatusEnum_open;
  @BuiltValueEnumConst(wireName: r'drafted')
  static const TemplateProposalStatusEnum drafted = _$templateProposalStatusEnum_drafted;
  @BuiltValueEnumConst(wireName: r'rejected')
  static const TemplateProposalStatusEnum rejected = _$templateProposalStatusEnum_rejected;

  static Serializer<TemplateProposalStatusEnum> get serializer => _$templateProposalStatusEnumSerializer;

  const TemplateProposalStatusEnum._(String name): super(name);

  static BuiltSet<TemplateProposalStatusEnum> get values => _$templateProposalStatusEnumValues;
  static TemplateProposalStatusEnum valueOf(String name) => _$templateProposalStatusEnumValueOf(name);
}

