//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/crypto_price.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_prices_response.g.dart';

/// CryptoPricesResponse
///
/// Properties:
/// * [usdtIrrMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [isStale] 
/// * [pricedAt] 
/// * [prices] 
@BuiltValue()
abstract class CryptoPricesResponse implements Built<CryptoPricesResponse, CryptoPricesResponseBuilder> {
  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'usdt_irr_minor')
  String get usdtIrrMinor;

  @BuiltValueField(wireName: r'is_stale')
  bool get isStale;

  @BuiltValueField(wireName: r'priced_at')
  DateTime get pricedAt;

  @BuiltValueField(wireName: r'prices')
  BuiltList<CryptoPrice> get prices;

  CryptoPricesResponse._();

  factory CryptoPricesResponse([void updates(CryptoPricesResponseBuilder b)]) = _$CryptoPricesResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoPricesResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoPricesResponse> get serializer => _$CryptoPricesResponseSerializer();
}

class _$CryptoPricesResponseSerializer implements PrimitiveSerializer<CryptoPricesResponse> {
  @override
  final Iterable<Type> types = const [CryptoPricesResponse, _$CryptoPricesResponse];

  @override
  final String wireName = r'CryptoPricesResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoPricesResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'usdt_irr_minor';
    yield serializers.serialize(
      object.usdtIrrMinor,
      specifiedType: const FullType(String),
    );
    yield r'is_stale';
    yield serializers.serialize(
      object.isStale,
      specifiedType: const FullType(bool),
    );
    yield r'priced_at';
    yield serializers.serialize(
      object.pricedAt,
      specifiedType: const FullType(DateTime),
    );
    yield r'prices';
    yield serializers.serialize(
      object.prices,
      specifiedType: const FullType(BuiltList, [FullType(CryptoPrice)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoPricesResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoPricesResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'usdt_irr_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.usdtIrrMinor = valueDes;
          break;
        case r'is_stale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.isStale = valueDes;
          break;
        case r'priced_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.pricedAt = valueDes;
          break;
        case r'prices':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(CryptoPrice)]),
          ) as BuiltList<CryptoPrice>;
          result.prices.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoPricesResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoPricesResponseBuilder();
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


