//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/admin_proposal_samples200_response_samples_inner.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_proposal_samples200_response.g.dart';

/// AdminProposalSamples200Response
///
/// Properties:
/// * [samples] 
@BuiltValue()
abstract class AdminProposalSamples200Response implements Built<AdminProposalSamples200Response, AdminProposalSamples200ResponseBuilder> {
  @BuiltValueField(wireName: r'samples')
  BuiltList<AdminProposalSamples200ResponseSamplesInner> get samples;

  AdminProposalSamples200Response._();

  factory AdminProposalSamples200Response([void updates(AdminProposalSamples200ResponseBuilder b)]) = _$AdminProposalSamples200Response;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminProposalSamples200ResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminProposalSamples200Response> get serializer => _$AdminProposalSamples200ResponseSerializer();
}

class _$AdminProposalSamples200ResponseSerializer implements PrimitiveSerializer<AdminProposalSamples200Response> {
  @override
  final Iterable<Type> types = const [AdminProposalSamples200Response, _$AdminProposalSamples200Response];

  @override
  final String wireName = r'AdminProposalSamples200Response';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminProposalSamples200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'samples';
    yield serializers.serialize(
      object.samples,
      specifiedType: const FullType(BuiltList, [FullType(AdminProposalSamples200ResponseSamplesInner)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminProposalSamples200Response object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminProposalSamples200ResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'samples':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(AdminProposalSamples200ResponseSamplesInner)]),
          ) as BuiltList<AdminProposalSamples200ResponseSamplesInner>;
          result.samples.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminProposalSamples200Response deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminProposalSamples200ResponseBuilder();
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


