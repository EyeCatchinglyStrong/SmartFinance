//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/fixture_result.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'draft_test_result.g.dart';

/// DraftTestResult
///
/// Properties:
/// * [passed] 
/// * [re2Safe] 
/// * [errors] 
/// * [fixtures] 
/// * [samplesMatched] 
/// * [samplesTotal] 
@BuiltValue()
abstract class DraftTestResult implements Built<DraftTestResult, DraftTestResultBuilder> {
  @BuiltValueField(wireName: r'passed')
  bool get passed;

  @BuiltValueField(wireName: r're2_safe')
  bool get re2Safe;

  @BuiltValueField(wireName: r'errors')
  BuiltList<String>? get errors;

  @BuiltValueField(wireName: r'fixtures')
  BuiltList<FixtureResult> get fixtures;

  @BuiltValueField(wireName: r'samples_matched')
  int get samplesMatched;

  @BuiltValueField(wireName: r'samples_total')
  int get samplesTotal;

  DraftTestResult._();

  factory DraftTestResult([void updates(DraftTestResultBuilder b)]) = _$DraftTestResult;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DraftTestResultBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DraftTestResult> get serializer => _$DraftTestResultSerializer();
}

class _$DraftTestResultSerializer implements PrimitiveSerializer<DraftTestResult> {
  @override
  final Iterable<Type> types = const [DraftTestResult, _$DraftTestResult];

  @override
  final String wireName = r'DraftTestResult';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DraftTestResult object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'passed';
    yield serializers.serialize(
      object.passed,
      specifiedType: const FullType(bool),
    );
    yield r're2_safe';
    yield serializers.serialize(
      object.re2Safe,
      specifiedType: const FullType(bool),
    );
    if (object.errors != null) {
      yield r'errors';
      yield serializers.serialize(
        object.errors,
        specifiedType: const FullType(BuiltList, [FullType(String)]),
      );
    }
    yield r'fixtures';
    yield serializers.serialize(
      object.fixtures,
      specifiedType: const FullType(BuiltList, [FullType(FixtureResult)]),
    );
    yield r'samples_matched';
    yield serializers.serialize(
      object.samplesMatched,
      specifiedType: const FullType(int),
    );
    yield r'samples_total';
    yield serializers.serialize(
      object.samplesTotal,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DraftTestResult object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DraftTestResultBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'passed':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.passed = valueDes;
          break;
        case r're2_safe':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.re2Safe = valueDes;
          break;
        case r'errors':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(String)]),
          ) as BuiltList<String>?;
          if (valueDes == null) continue;
          result.errors.replace(valueDes);
          break;
        case r'fixtures':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(FixtureResult)]),
          ) as BuiltList<FixtureResult>;
          result.fixtures.replace(valueDes);
          break;
        case r'samples_matched':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.samplesMatched = valueDes;
          break;
        case r'samples_total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.samplesTotal = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DraftTestResult deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DraftTestResultBuilder();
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


