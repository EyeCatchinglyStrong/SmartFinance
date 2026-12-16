//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/crypto_balances_response_results_inner.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_balances_response.g.dart';

/// CryptoBalancesResponse
///
/// Properties:
/// * [results] 
@BuiltValue()
abstract class CryptoBalancesResponse implements Built<CryptoBalancesResponse, CryptoBalancesResponseBuilder> {
  @BuiltValueField(wireName: r'results')
  BuiltList<CryptoBalancesResponseResultsInner> get results;

  CryptoBalancesResponse._();

  factory CryptoBalancesResponse([void updates(CryptoBalancesResponseBuilder b)]) = _$CryptoBalancesResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoBalancesResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoBalancesResponse> get serializer => _$CryptoBalancesResponseSerializer();
}

class _$CryptoBalancesResponseSerializer implements PrimitiveSerializer<CryptoBalancesResponse> {
  @override
  final Iterable<Type> types = const [CryptoBalancesResponse, _$CryptoBalancesResponse];

  @override
  final String wireName = r'CryptoBalancesResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoBalancesResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'results';
    yield serializers.serialize(
      object.results,
      specifiedType: const FullType(BuiltList, [FullType(CryptoBalancesResponseResultsInner)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoBalancesResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoBalancesResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'results':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(CryptoBalancesResponseResultsInner)]),
          ) as BuiltList<CryptoBalancesResponseResultsInner>;
          result.results.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoBalancesResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoBalancesResponseBuilder();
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


