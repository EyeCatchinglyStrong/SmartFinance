//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'submit_skeletons202_response.g.dart';

/// SubmitSkeletons202Response
///
/// Properties:
/// * [accepted] 
/// * [rejectedPii] 
/// * [duplicates] 
@BuiltValue()
abstract class SubmitSkeletons202Response implements Built<SubmitSkeletons202Response, SubmitSkeletons202ResponseBuilder> {
  @BuiltValueField(wireName: r'accepted')
  int get accepted;

  @BuiltValueField(wireName: r'rejected_pii')
  int get rejectedPii;

  @BuiltValueField(wireName: r'duplicates')
  int get duplicates;

  SubmitSkeletons202Response._();

  factory SubmitSkeletons202Response([void updates(SubmitSkeletons202ResponseBuilder b)]) = _$SubmitSkeletons202Response;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SubmitSkeletons202ResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SubmitSkeletons202Response> get serializer => _$SubmitSkeletons202ResponseSerializer();
}

class _$SubmitSkeletons202ResponseSerializer implements PrimitiveSerializer<SubmitSkeletons202Response> {
  @override
  final Iterable<Type> types = const [SubmitSkeletons202Response, _$SubmitSkeletons202Response];

  @override
  final String wireName = r'SubmitSkeletons202Response';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SubmitSkeletons202Response object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'accepted';
    yield serializers.serialize(
      object.accepted,
      specifiedType: const FullType(int),
    );
    yield r'rejected_pii';
    yield serializers.serialize(
      object.rejectedPii,
      specifiedType: const FullType(int),
    );
    yield r'duplicates';
    yield serializers.serialize(
      object.duplicates,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SubmitSkeletons202Response object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SubmitSkeletons202ResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'accepted':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.accepted = valueDes;
          break;
        case r'rejected_pii':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.rejectedPii = valueDes;
          break;
        case r'duplicates':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.duplicates = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SubmitSkeletons202Response deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SubmitSkeletons202ResponseBuilder();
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


