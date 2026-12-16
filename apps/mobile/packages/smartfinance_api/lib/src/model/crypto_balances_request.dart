//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/crypto_wallet_ref.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_balances_request.g.dart';

/// CryptoBalancesRequest
///
/// Properties:
/// * [wallets] 
@BuiltValue()
abstract class CryptoBalancesRequest implements Built<CryptoBalancesRequest, CryptoBalancesRequestBuilder> {
  @BuiltValueField(wireName: r'wallets')
  BuiltList<CryptoWalletRef> get wallets;

  CryptoBalancesRequest._();

  factory CryptoBalancesRequest([void updates(CryptoBalancesRequestBuilder b)]) = _$CryptoBalancesRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoBalancesRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoBalancesRequest> get serializer => _$CryptoBalancesRequestSerializer();
}

class _$CryptoBalancesRequestSerializer implements PrimitiveSerializer<CryptoBalancesRequest> {
  @override
  final Iterable<Type> types = const [CryptoBalancesRequest, _$CryptoBalancesRequest];

  @override
  final String wireName = r'CryptoBalancesRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoBalancesRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'wallets';
    yield serializers.serialize(
      object.wallets,
      specifiedType: const FullType(BuiltList, [FullType(CryptoWalletRef)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoBalancesRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoBalancesRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'wallets':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(CryptoWalletRef)]),
          ) as BuiltList<CryptoWalletRef>;
          result.wallets.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoBalancesRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoBalancesRequestBuilder();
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


