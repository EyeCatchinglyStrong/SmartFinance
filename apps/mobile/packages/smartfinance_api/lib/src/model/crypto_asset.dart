//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_asset.g.dart';

/// CryptoAsset
///
/// Properties:
/// * [symbol] 
/// * [contractAddress] 
/// * [balanceRaw] - Smallest on-chain unit as a decimal string
/// * [decimals] 
@BuiltValue()
abstract class CryptoAsset implements Built<CryptoAsset, CryptoAssetBuilder> {
  @BuiltValueField(wireName: r'symbol')
  String get symbol;

  @BuiltValueField(wireName: r'contract_address')
  String? get contractAddress;

  /// Smallest on-chain unit as a decimal string
  @BuiltValueField(wireName: r'balance_raw')
  String get balanceRaw;

  @BuiltValueField(wireName: r'decimals')
  int get decimals;

  CryptoAsset._();

  factory CryptoAsset([void updates(CryptoAssetBuilder b)]) = _$CryptoAsset;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoAssetBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoAsset> get serializer => _$CryptoAssetSerializer();
}

class _$CryptoAssetSerializer implements PrimitiveSerializer<CryptoAsset> {
  @override
  final Iterable<Type> types = const [CryptoAsset, _$CryptoAsset];

  @override
  final String wireName = r'CryptoAsset';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoAsset object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'symbol';
    yield serializers.serialize(
      object.symbol,
      specifiedType: const FullType(String),
    );
    if (object.contractAddress != null) {
      yield r'contract_address';
      yield serializers.serialize(
        object.contractAddress,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'balance_raw';
    yield serializers.serialize(
      object.balanceRaw,
      specifiedType: const FullType(String),
    );
    yield r'decimals';
    yield serializers.serialize(
      object.decimals,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoAsset object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoAssetBuilder result,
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
        case r'contract_address':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.contractAddress = valueDes;
          break;
        case r'balance_raw':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.balanceRaw = valueDes;
          break;
        case r'decimals':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.decimals = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoAsset deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoAssetBuilder();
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


