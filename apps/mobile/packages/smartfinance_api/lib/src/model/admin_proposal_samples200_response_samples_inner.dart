//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_proposal_samples200_response_samples_inner.g.dart';

/// AdminProposalSamples200ResponseSamplesInner
///
/// Properties:
/// * [skeletonText] 
/// * [deviceCount] 
@BuiltValue()
abstract class AdminProposalSamples200ResponseSamplesInner implements Built<AdminProposalSamples200ResponseSamplesInner, AdminProposalSamples200ResponseSamplesInnerBuilder> {
  @BuiltValueField(wireName: r'skeleton_text')
  String get skeletonText;

  @BuiltValueField(wireName: r'device_count')
  int get deviceCount;

  AdminProposalSamples200ResponseSamplesInner._();

  factory AdminProposalSamples200ResponseSamplesInner([void updates(AdminProposalSamples200ResponseSamplesInnerBuilder b)]) = _$AdminProposalSamples200ResponseSamplesInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminProposalSamples200ResponseSamplesInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminProposalSamples200ResponseSamplesInner> get serializer => _$AdminProposalSamples200ResponseSamplesInnerSerializer();
}

class _$AdminProposalSamples200ResponseSamplesInnerSerializer implements PrimitiveSerializer<AdminProposalSamples200ResponseSamplesInner> {
  @override
  final Iterable<Type> types = const [AdminProposalSamples200ResponseSamplesInner, _$AdminProposalSamples200ResponseSamplesInner];

  @override
  final String wireName = r'AdminProposalSamples200ResponseSamplesInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminProposalSamples200ResponseSamplesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'skeleton_text';
    yield serializers.serialize(
      object.skeletonText,
      specifiedType: const FullType(String),
    );
    yield r'device_count';
    yield serializers.serialize(
      object.deviceCount,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminProposalSamples200ResponseSamplesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminProposalSamples200ResponseSamplesInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'skeleton_text':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.skeletonText = valueDes;
          break;
        case r'device_count':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.deviceCount = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminProposalSamples200ResponseSamplesInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminProposalSamples200ResponseSamplesInnerBuilder();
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


