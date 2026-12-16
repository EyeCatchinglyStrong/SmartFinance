//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'allocate_money_response.g.dart';

/// AllocateMoneyResponse
///
/// Properties:
/// * [parts] 
@BuiltValue()
abstract class AllocateMoneyResponse implements Built<AllocateMoneyResponse, AllocateMoneyResponseBuilder> {
  @BuiltValueField(wireName: r'parts')
  BuiltList<Money> get parts;

  AllocateMoneyResponse._();

  factory AllocateMoneyResponse([void updates(AllocateMoneyResponseBuilder b)]) = _$AllocateMoneyResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AllocateMoneyResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AllocateMoneyResponse> get serializer => _$AllocateMoneyResponseSerializer();
}

class _$AllocateMoneyResponseSerializer implements PrimitiveSerializer<AllocateMoneyResponse> {
  @override
  final Iterable<Type> types = const [AllocateMoneyResponse, _$AllocateMoneyResponse];

  @override
  final String wireName = r'AllocateMoneyResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AllocateMoneyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'parts';
    yield serializers.serialize(
      object.parts,
      specifiedType: const FullType(BuiltList, [FullType(Money)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AllocateMoneyResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AllocateMoneyResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'parts':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(Money)]),
          ) as BuiltList<Money>;
          result.parts.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AllocateMoneyResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AllocateMoneyResponseBuilder();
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


