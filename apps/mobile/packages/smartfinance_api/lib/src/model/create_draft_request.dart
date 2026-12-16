//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'create_draft_request.g.dart';

/// CreateDraftRequest
///
/// Properties:
/// * [source_] 
/// * [templateId] 
/// * [proposalId] 
/// * [bankId] 
@BuiltValue()
abstract class CreateDraftRequest implements Built<CreateDraftRequest, CreateDraftRequestBuilder> {
  @BuiltValueField(wireName: r'source')
  CreateDraftRequestSource_Enum get source_;
  // enum source_Enum {  template,  proposal,  empty,  };

  @BuiltValueField(wireName: r'template_id')
  String? get templateId;

  @BuiltValueField(wireName: r'proposal_id')
  String? get proposalId;

  @BuiltValueField(wireName: r'bank_id')
  String? get bankId;

  CreateDraftRequest._();

  factory CreateDraftRequest([void updates(CreateDraftRequestBuilder b)]) = _$CreateDraftRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CreateDraftRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CreateDraftRequest> get serializer => _$CreateDraftRequestSerializer();
}

class _$CreateDraftRequestSerializer implements PrimitiveSerializer<CreateDraftRequest> {
  @override
  final Iterable<Type> types = const [CreateDraftRequest, _$CreateDraftRequest];

  @override
  final String wireName = r'CreateDraftRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CreateDraftRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'source';
    yield serializers.serialize(
      object.source_,
      specifiedType: const FullType(CreateDraftRequestSource_Enum),
    );
    if (object.templateId != null) {
      yield r'template_id';
      yield serializers.serialize(
        object.templateId,
        specifiedType: const FullType(String),
      );
    }
    if (object.proposalId != null) {
      yield r'proposal_id';
      yield serializers.serialize(
        object.proposalId,
        specifiedType: const FullType(String),
      );
    }
    if (object.bankId != null) {
      yield r'bank_id';
      yield serializers.serialize(
        object.bankId,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    CreateDraftRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CreateDraftRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'source':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CreateDraftRequestSource_Enum),
          ) as CreateDraftRequestSource_Enum;
          result.source_ = valueDes;
          break;
        case r'template_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.templateId = valueDes;
          break;
        case r'proposal_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.proposalId = valueDes;
          break;
        case r'bank_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.bankId = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CreateDraftRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CreateDraftRequestBuilder();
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


class CreateDraftRequestSource_Enum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'template')
  static const CreateDraftRequestSource_Enum template = _$createDraftRequestSourceEnum_template;
  @BuiltValueEnumConst(wireName: r'proposal')
  static const CreateDraftRequestSource_Enum proposal = _$createDraftRequestSourceEnum_proposal;
  @BuiltValueEnumConst(wireName: r'empty')
  static const CreateDraftRequestSource_Enum empty = _$createDraftRequestSourceEnum_empty;

  static Serializer<CreateDraftRequestSource_Enum> get serializer => _$createDraftRequestSourceEnumSerializer;

  const CreateDraftRequestSource_Enum._(String name): super(name);

  static BuiltSet<CreateDraftRequestSource_Enum> get values => _$createDraftRequestSourceEnumValues;
  static CreateDraftRequestSource_Enum valueOf(String name) => _$createDraftRequestSourceEnumValueOf(name);
}

