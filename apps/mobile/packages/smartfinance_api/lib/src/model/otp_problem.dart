//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/problem.dart';
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/invalid_param.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'otp_problem.g.dart';

/// OtpProblem
///
/// Properties:
/// * [type] - Stable identifier under https://smartfinance.ir/problems/.
/// * [title] - Short localized summary.
/// * [status] 
/// * [detail] - Localized human-readable explanation. Never contains stack traces.
/// * [instance] - Request path that produced the error.
/// * [requestId] 
/// * [invalidParams] 
/// * [remainingAttempts] 
@BuiltValue()
abstract class OtpProblem implements Problem, Built<OtpProblem, OtpProblemBuilder> {
  @BuiltValueField(wireName: r'remaining_attempts')
  int? get remainingAttempts;

  OtpProblem._();

  factory OtpProblem([void updates(OtpProblemBuilder b)]) = _$OtpProblem;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(OtpProblemBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<OtpProblem> get serializer => _$OtpProblemSerializer();
}

class _$OtpProblemSerializer implements PrimitiveSerializer<OtpProblem> {
  @override
  final Iterable<Type> types = const [OtpProblem, _$OtpProblem];

  @override
  final String wireName = r'OtpProblem';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    OtpProblem object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'instance';
    yield serializers.serialize(
      object.instance,
      specifiedType: const FullType(String),
    );
    yield r'request_id';
    yield serializers.serialize(
      object.requestId,
      specifiedType: const FullType(String),
    );
    if (object.invalidParams != null) {
      yield r'invalid_params';
      yield serializers.serialize(
        object.invalidParams,
        specifiedType: const FullType(BuiltList, [FullType(InvalidParam)]),
      );
    }
    if (object.detail != null) {
      yield r'detail';
      yield serializers.serialize(
        object.detail,
        specifiedType: const FullType(String),
      );
    }
    yield r'type';
    yield serializers.serialize(
      object.type,
      specifiedType: const FullType(String),
    );
    yield r'title';
    yield serializers.serialize(
      object.title,
      specifiedType: const FullType(String),
    );
    if (object.remainingAttempts != null) {
      yield r'remaining_attempts';
      yield serializers.serialize(
        object.remainingAttempts,
        specifiedType: const FullType(int),
      );
    }
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    OtpProblem object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required OtpProblemBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'instance':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.instance = valueDes;
          break;
        case r'request_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.requestId = valueDes;
          break;
        case r'invalid_params':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(InvalidParam)]),
          ) as BuiltList<InvalidParam>?;
          if (valueDes == null) continue;
          result.invalidParams.replace(valueDes);
          break;
        case r'detail':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.detail = valueDes;
          break;
        case r'type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.type = valueDes;
          break;
        case r'title':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.title = valueDes;
          break;
        case r'remaining_attempts':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(int),
          ) as int?;
          if (valueDes == null) continue;
          result.remainingAttempts = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.status = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  OtpProblem deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = OtpProblemBuilder();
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


