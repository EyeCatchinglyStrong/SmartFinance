//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_wallet_ref.g.dart';

/// CryptoWalletRef
///
/// Properties:
/// * [chain] 
/// * [network] 
/// * [address] - Public address only (INV-8)
@BuiltValue()
abstract class CryptoWalletRef implements Built<CryptoWalletRef, CryptoWalletRefBuilder> {
  @BuiltValueField(wireName: r'chain')
  CryptoWalletRefChainEnum get chain;
  // enum chainEnum {  evm,  bitcoin,  tron,  };

  @BuiltValueField(wireName: r'network')
  CryptoWalletRefNetworkEnum get network;
  // enum networkEnum {  ethereum,  arbitrum,  polygon,  bsc,  bitcoin,  tron,  };

  /// Public address only (INV-8)
  @BuiltValueField(wireName: r'address')
  String get address;

  CryptoWalletRef._();

  factory CryptoWalletRef([void updates(CryptoWalletRefBuilder b)]) = _$CryptoWalletRef;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoWalletRefBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoWalletRef> get serializer => _$CryptoWalletRefSerializer();
}

class _$CryptoWalletRefSerializer implements PrimitiveSerializer<CryptoWalletRef> {
  @override
  final Iterable<Type> types = const [CryptoWalletRef, _$CryptoWalletRef];

  @override
  final String wireName = r'CryptoWalletRef';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoWalletRef object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'chain';
    yield serializers.serialize(
      object.chain,
      specifiedType: const FullType(CryptoWalletRefChainEnum),
    );
    yield r'network';
    yield serializers.serialize(
      object.network,
      specifiedType: const FullType(CryptoWalletRefNetworkEnum),
    );
    yield r'address';
    yield serializers.serialize(
      object.address,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoWalletRef object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoWalletRefBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'chain':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CryptoWalletRefChainEnum),
          ) as CryptoWalletRefChainEnum;
          result.chain = valueDes;
          break;
        case r'network':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CryptoWalletRefNetworkEnum),
          ) as CryptoWalletRefNetworkEnum;
          result.network = valueDes;
          break;
        case r'address':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.address = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoWalletRef deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoWalletRefBuilder();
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


class CryptoWalletRefChainEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'evm')
  static const CryptoWalletRefChainEnum evm = _$cryptoWalletRefChainEnum_evm;
  @BuiltValueEnumConst(wireName: r'bitcoin')
  static const CryptoWalletRefChainEnum bitcoin = _$cryptoWalletRefChainEnum_bitcoin;
  @BuiltValueEnumConst(wireName: r'tron')
  static const CryptoWalletRefChainEnum tron = _$cryptoWalletRefChainEnum_tron;

  static Serializer<CryptoWalletRefChainEnum> get serializer => _$cryptoWalletRefChainEnumSerializer;

  const CryptoWalletRefChainEnum._(String name): super(name);

  static BuiltSet<CryptoWalletRefChainEnum> get values => _$cryptoWalletRefChainEnumValues;
  static CryptoWalletRefChainEnum valueOf(String name) => _$cryptoWalletRefChainEnumValueOf(name);
}

class CryptoWalletRefNetworkEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'ethereum')
  static const CryptoWalletRefNetworkEnum ethereum = _$cryptoWalletRefNetworkEnum_ethereum;
  @BuiltValueEnumConst(wireName: r'arbitrum')
  static const CryptoWalletRefNetworkEnum arbitrum = _$cryptoWalletRefNetworkEnum_arbitrum;
  @BuiltValueEnumConst(wireName: r'polygon')
  static const CryptoWalletRefNetworkEnum polygon = _$cryptoWalletRefNetworkEnum_polygon;
  @BuiltValueEnumConst(wireName: r'bsc')
  static const CryptoWalletRefNetworkEnum bsc = _$cryptoWalletRefNetworkEnum_bsc;
  @BuiltValueEnumConst(wireName: r'bitcoin')
  static const CryptoWalletRefNetworkEnum bitcoin = _$cryptoWalletRefNetworkEnum_bitcoin;
  @BuiltValueEnumConst(wireName: r'tron')
  static const CryptoWalletRefNetworkEnum tron = _$cryptoWalletRefNetworkEnum_tron;

  static Serializer<CryptoWalletRefNetworkEnum> get serializer => _$cryptoWalletRefNetworkEnumSerializer;

  const CryptoWalletRefNetworkEnum._(String name): super(name);

  static BuiltSet<CryptoWalletRefNetworkEnum> get values => _$cryptoWalletRefNetworkEnumValues;
  static CryptoWalletRefNetworkEnum valueOf(String name) => _$cryptoWalletRefNetworkEnumValueOf(name);
}

