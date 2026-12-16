//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_price.g.dart';

/// CryptoPrice
///
/// Properties:
/// * [symbol] 
/// * [usdCents] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [irrMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [change24hBp] - Basis points (1% = 100); not money
@BuiltValue()
abstract class CryptoPrice implements Built<CryptoPrice, CryptoPriceBuilder> {
  @BuiltValueField(wireName: r'symbol')
  String get symbol;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'usd_cents')
  String get usdCents;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'irr_minor')
  String get irrMinor;

  /// Basis points (1% = 100); not money
  @BuiltValueField(wireName: r'change_24h_bp')
  int get change24hBp;

  CryptoPrice._();

  factory CryptoPrice([void updates(CryptoPriceBuilder b)]) = _$CryptoPrice;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoPriceBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoPrice> get serializer => _$CryptoPriceSerializer();
}

class _$CryptoPriceSerializer implements PrimitiveSerializer<CryptoPrice> {
  @override
  final Iterable<Type> types = const [CryptoPrice, _$CryptoPrice];

  @override
  final String wireName = r'CryptoPrice';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoPrice object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'symbol';
    yield serializers.serialize(
      object.symbol,
      specifiedType: const FullType(String),
    );
    yield r'usd_cents';
    yield serializers.serialize(
      object.usdCents,
      specifiedType: const FullType(String),
    );
    yield r'irr_minor';
    yield serializers.serialize(
      object.irrMinor,
      specifiedType: const FullType(String),
    );
    yield r'change_24h_bp';
    yield serializers.serialize(
      object.change24hBp,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoPrice object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoPriceBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'symbol':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.symbol = valueDes;
          break;
        case r'usd_cents':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.usdCents = valueDes;
          break;
        case r'irr_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.irrMinor = valueDes;
          break;
        case r'change_24h_bp':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.change24hBp = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoPrice deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoPriceBuilder();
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


