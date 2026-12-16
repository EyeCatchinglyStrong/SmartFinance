//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/invalid_param.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'problem.g.dart';

/// RFC 7807 problem document with SmartFinance extensions.
///
/// Properties:
/// * [type] - Stable identifier under https://smartfinance.ir/problems/.
/// * [title] - Short localized summary.
/// * [status] 
/// * [detail] - Localized human-readable explanation. Never contains stack traces.
/// * [instance] - Request path that produced the error.
/// * [requestId] 
/// * [invalidParams] 
@BuiltValue(instantiable: false)
abstract class Problem  {
  /// Stable identifier under https://smartfinance.ir/problems/.
  @BuiltValueField(wireName: r'type')
  String get type;

  /// Short localized summary.
  @BuiltValueField(wireName: r'title')
  String get title;

  @BuiltValueField(wireName: r'status')
  int get status;

  /// Localized human-readable explanation. Never contains stack traces.
  @BuiltValueField(wireName: r'detail')
  String? get detail;

  /// Request path that produced the error.
  @BuiltValueField(wireName: r'instance')
  String get instance;

  @BuiltValueField(wireName: r'request_id')
  String get requestId;

  @BuiltValueField(wireName: r'invalid_params')
  BuiltList<InvalidParam>? get invalidParams;

  @BuiltValueSerializer(custom: true)
  static Serializer<Problem> get serializer => _$ProblemSerializer();
}

class _$ProblemSerializer implements PrimitiveSerializer<Problem> {
  @override
  final Iterable<Type> types = const [Problem];

  @override
  final String wireName = r'Problem';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    Problem object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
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
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(int),
    );
    if (object.detail != null) {
      yield r'detail';
      yield serializers.serialize(
        object.detail,
        specifiedType: const FullType(String),
      );
    }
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
  }

  @override
  Object serialize(
    Serializers serializers,
    Problem object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  @override
  Problem deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.deserialize(serialized, specifiedType: FullType($Problem)) as $Problem;
  }
}


/// a concrete implementation of [Problem], since [Problem] is not instantiable
@BuiltValue(instantiable: true)
abstract class $Problem implements Problem, Built<$Problem, $ProblemBuilder> {
  $Problem._();

  factory $Problem([void Function($ProblemBuilder)? updates]) = _$$Problem;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults($ProblemBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<$Problem> get serializer => _$$ProblemSerializer();
}

class _$$ProblemSerializer implements PrimitiveSerializer<$Problem> {
  @override
  final Iterable<Type> types = const [$Problem, _$$Problem];

  @override
  final String wireName = r'$Problem';

  @override
  Object serialize(
    Serializers serializers,
    $Problem object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return serializers.serialize(object, specifiedType: FullType(Problem))!;
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ProblemBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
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
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.status = valueDes;
          break;
        case r'detail':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.detail = valueDes;
          break;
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
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  $Problem deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = $ProblemBuilder();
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

