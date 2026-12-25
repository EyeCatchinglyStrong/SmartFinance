//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'voice_label_response_proposals_inner.g.dart';

/// VoiceLabelResponseProposalsInner
///
/// Properties:
/// * [rowId]
/// * [merchantKey]
/// * [merchantDisplayFa]
/// * [categoryId]
/// * [confidence]
/// * [replacesUserLabel]
/// * [reasonFa]
@BuiltValue()
abstract class VoiceLabelResponseProposalsInner implements Built<VoiceLabelResponseProposalsInner, VoiceLabelResponseProposalsInnerBuilder> {
  @BuiltValueField(wireName: r'row_id')
  String get rowId;

  @BuiltValueField(wireName: r'merchant_key')
  String? get merchantKey;

  @BuiltValueField(wireName: r'merchant_display_fa')
  String? get merchantDisplayFa;

  @BuiltValueField(wireName: r'category_id')
  String? get categoryId;

  @BuiltValueField(wireName: r'confidence')
  num? get confidence;

  @BuiltValueField(wireName: r'replaces_user_label')
  bool? get replacesUserLabel;

  @BuiltValueField(wireName: r'reason_fa')
  String? get reasonFa;

  VoiceLabelResponseProposalsInner._();

  factory VoiceLabelResponseProposalsInner([void updates(VoiceLabelResponseProposalsInnerBuilder b)]) = _$VoiceLabelResponseProposalsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(VoiceLabelResponseProposalsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<VoiceLabelResponseProposalsInner> get serializer => _$VoiceLabelResponseProposalsInnerSerializer();
}

class _$VoiceLabelResponseProposalsInnerSerializer implements PrimitiveSerializer<VoiceLabelResponseProposalsInner> {
  @override
  final Iterable<Type> types = const [VoiceLabelResponseProposalsInner, _$VoiceLabelResponseProposalsInner];

  @override
  final String wireName = r'VoiceLabelResponseProposalsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    VoiceLabelResponseProposalsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'row_id';
    yield serializers.serialize(
      object.rowId,
      specifiedType: const FullType(String),
    );
    if (object.merchantKey != null) {
      yield r'merchant_key';
      yield serializers.serialize(
        object.merchantKey,
        specifiedType: const FullType(String),
      );
    }
    if (object.merchantDisplayFa != null) {
      yield r'merchant_display_fa';
      yield serializers.serialize(
        object.merchantDisplayFa,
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
    if (object.confidence != null) {
      yield r'confidence';
      yield serializers.serialize(
        object.confidence,
        specifiedType: const FullType(num),
      );
    }
    if (object.replacesUserLabel != null) {
      yield r'replaces_user_label';
      yield serializers.serialize(
        object.replacesUserLabel,
        specifiedType: const FullType(bool),
      );
    }
    if (object.reasonFa != null) {
      yield r'reason_fa';
      yield serializers.serialize(
        object.reasonFa,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    VoiceLabelResponseProposalsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required VoiceLabelResponseProposalsInnerBuilder result,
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
        case r'merchant_key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.merchantKey = valueDes;
          break;
        case r'merchant_display_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.merchantDisplayFa = valueDes;
          break;
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.categoryId = valueDes;
          break;
        case r'confidence':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(num),
          ) as num?;
          if (valueDes == null) continue;
          result.confidence = valueDes;
          break;
        case r'replaces_user_label':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(bool),
          ) as bool?;
          if (valueDes == null) continue;
          result.replacesUserLabel = valueDes;
          break;
        case r'reason_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.reasonFa = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  VoiceLabelResponseProposalsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = VoiceLabelResponseProposalsInnerBuilder();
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
