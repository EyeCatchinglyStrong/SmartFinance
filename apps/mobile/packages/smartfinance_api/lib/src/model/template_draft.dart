//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/draft_test_result.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'template_draft.g.dart';

/// TemplateDraft
///
/// Properties:
/// * [id] 
/// * [bankId] 
/// * [baseTemplateId] 
/// * [proposalId] 
/// * [yaml] - Template YAML (catalog/templates format) incl. synthetic fixtures
/// * [version] 
/// * [lastTest] 
/// * [updatedAt] 
@BuiltValue()
abstract class TemplateDraft implements Built<TemplateDraft, TemplateDraftBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'bank_id')
  String get bankId;

  @BuiltValueField(wireName: r'base_template_id')
  String? get baseTemplateId;

  @BuiltValueField(wireName: r'proposal_id')
  String? get proposalId;

  /// Template YAML (catalog/templates format) incl. synthetic fixtures
  @BuiltValueField(wireName: r'yaml')
  String get yaml;

  @BuiltValueField(wireName: r'version')
  int get version;

  @BuiltValueField(wireName: r'last_test')
  DraftTestResult? get lastTest;

  @BuiltValueField(wireName: r'updated_at')
  DateTime get updatedAt;

  TemplateDraft._();

  factory TemplateDraft([void updates(TemplateDraftBuilder b)]) = _$TemplateDraft;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TemplateDraftBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TemplateDraft> get serializer => _$TemplateDraftSerializer();
}

class _$TemplateDraftSerializer implements PrimitiveSerializer<TemplateDraft> {
  @override
  final Iterable<Type> types = const [TemplateDraft, _$TemplateDraft];

  @override
  final String wireName = r'TemplateDraft';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TemplateDraft object, {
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
    if (object.proposalId != null) {
      yield r'proposal_id';
      yield serializers.serialize(
        object.proposalId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'yaml';
    yield serializers.serialize(
      object.yaml,
      specifiedType: const FullType(String),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(int),
    );
    if (object.lastTest != null) {
      yield r'last_test';
      yield serializers.serialize(
        object.lastTest,
        specifiedType: const FullType.nullable(DraftTestResult),
      );
    }
    yield r'updated_at';
    yield serializers.serialize(
      object.updatedAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TemplateDraft object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TemplateDraftBuilder result,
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
        case r'proposal_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.proposalId = valueDes;
          break;
        case r'yaml':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.yaml = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.version = valueDes;
          break;
        case r'last_test':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DraftTestResult),
          ) as DraftTestResult?;
          if (valueDes == null) continue;
          result.lastTest.replace(valueDes);
          break;
        case r'updated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.updatedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TemplateDraft deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TemplateDraftBuilder();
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


