//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'allocate_money_request.g.dart';

/// AllocateMoneyRequest
///
/// Properties:
/// * [total] 
/// * [ratios] - Non-negative integer weights. At least one must be greater than zero.
@BuiltValue()
abstract class AllocateMoneyRequest implements Built<AllocateMoneyRequest, AllocateMoneyRequestBuilder> {
  @BuiltValueField(wireName: r'total')
  Money get total;

  /// Non-negative integer weights. At least one must be greater than zero.
  @BuiltValueField(wireName: r'ratios')
  BuiltList<int> get ratios;

  AllocateMoneyRequest._();

  factory AllocateMoneyRequest([void updates(AllocateMoneyRequestBuilder b)]) = _$AllocateMoneyRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AllocateMoneyRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AllocateMoneyRequest> get serializer => _$AllocateMoneyRequestSerializer();
}

class _$AllocateMoneyRequestSerializer implements PrimitiveSerializer<AllocateMoneyRequest> {
  @override
  final Iterable<Type> types = const [AllocateMoneyRequest, _$AllocateMoneyRequest];

  @override
  final String wireName = r'AllocateMoneyRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AllocateMoneyRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'total';
    yield serializers.serialize(
      object.total,
      specifiedType: const FullType(Money),
    );
    yield r'ratios';
    yield serializers.serialize(
      object.ratios,
      specifiedType: const FullType(BuiltList, [FullType(int)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AllocateMoneyRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AllocateMoneyRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Money),
          ) as Money;
          result.total.replace(valueDes);
          break;
        case r'ratios':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(int)]),
          ) as BuiltList<int>;
          result.ratios.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AllocateMoneyRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AllocateMoneyRequestBuilder();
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


