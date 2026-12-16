//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_template.g.dart';

/// AdminTemplate
///
/// Properties:
/// * [templateId] 
/// * [bankId] 
/// * [version] 
/// * [matchRateBp] - null when fewer than 5 devices contributed in 7 days
/// * [fixturesPassing] 
/// * [openProposals] 
/// * [needsReview] 
@BuiltValue()
abstract class AdminTemplate implements Built<AdminTemplate, AdminTemplateBuilder> {
  @BuiltValueField(wireName: r'template_id')
  String get templateId;

  @BuiltValueField(wireName: r'bank_id')
  String get bankId;

  @BuiltValueField(wireName: r'version')
  String get version;

  /// null when fewer than 5 devices contributed in 7 days
  @BuiltValueField(wireName: r'match_rate_bp')
  int? get matchRateBp;

  @BuiltValueField(wireName: r'fixtures_passing')
  int get fixturesPassing;

  @BuiltValueField(wireName: r'open_proposals')
  int get openProposals;

  @BuiltValueField(wireName: r'needs_review')
  bool get needsReview;

  AdminTemplate._();

  factory AdminTemplate([void updates(AdminTemplateBuilder b)]) = _$AdminTemplate;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminTemplateBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminTemplate> get serializer => _$AdminTemplateSerializer();
}

class _$AdminTemplateSerializer implements PrimitiveSerializer<AdminTemplate> {
  @override
  final Iterable<Type> types = const [AdminTemplate, _$AdminTemplate];

  @override
  final String wireName = r'AdminTemplate';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminTemplate object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'template_id';
    yield serializers.serialize(
      object.templateId,
      specifiedType: const FullType(String),
    );
    yield r'bank_id';
    yield serializers.serialize(
      object.bankId,
      specifiedType: const FullType(String),
    );
    yield r'version';
    yield serializers.serialize(
      object.version,
      specifiedType: const FullType(String),
    );
    if (object.matchRateBp != null) {
      yield r'match_rate_bp';
      yield serializers.serialize(
        object.matchRateBp,
        specifiedType: const FullType.nullable(int),
      );
    }
    yield r'fixtures_passing';
    yield serializers.serialize(
      object.fixturesPassing,
      specifiedType: const FullType(int),
    );
    yield r'open_proposals';
    yield serializers.serialize(
      object.openProposals,
      specifiedType: const FullType(int),
    );
    yield r'needs_review';
    yield serializers.serialize(
      object.needsReview,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminTemplate object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminTemplateBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'template_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.templateId = valueDes;
          break;
        case r'bank_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.bankId = valueDes;
          break;
        case r'version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.version = valueDes;
          break;
        case r'match_rate_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.matchRateBp = valueDes;
          break;
        case r'fixtures_passing':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.fixturesPassing = valueDes;
          break;
        case r'open_proposals':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.openProposals = valueDes;
          break;
        case r'needs_review':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.needsReview = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminTemplate deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminTemplateBuilder();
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


