//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'fixture_result.g.dart';

/// FixtureResult
///
/// Properties:
/// * [fixtureId] 
/// * [passed] 
/// * [diff] - Expected vs actual field diff (synthetic fixture values only)
@BuiltValue()
abstract class FixtureResult implements Built<FixtureResult, FixtureResultBuilder> {
  @BuiltValueField(wireName: r'fixture_id')
  String get fixtureId;

  @BuiltValueField(wireName: r'passed')
  bool get passed;

  /// Expected vs actual field diff (synthetic fixture values only)
  @BuiltValueField(wireName: r'diff')
  String? get diff;

  FixtureResult._();

  factory FixtureResult([void updates(FixtureResultBuilder b)]) = _$FixtureResult;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(FixtureResultBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<FixtureResult> get serializer => _$FixtureResultSerializer();
}

class _$FixtureResultSerializer implements PrimitiveSerializer<FixtureResult> {
  @override
  final Iterable<Type> types = const [FixtureResult, _$FixtureResult];

  @override
  final String wireName = r'FixtureResult';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    FixtureResult object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'fixture_id';
    yield serializers.serialize(
      object.fixtureId,
      specifiedType: const FullType(String),
    );
    yield r'passed';
    yield serializers.serialize(
      object.passed,
      specifiedType: const FullType(bool),
    );
    if (object.diff != null) {
      yield r'diff';
      yield serializers.serialize(
        object.diff,
        specifiedType: const FullType.nullable(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    FixtureResult object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required FixtureResultBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'fixture_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.fixtureId = valueDes;
          break;
        case r'passed':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.passed = valueDes;
          break;
        case r'diff':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.diff = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  FixtureResult deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = FixtureResultBuilder();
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


