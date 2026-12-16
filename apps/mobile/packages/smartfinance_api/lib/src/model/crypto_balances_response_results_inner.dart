//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/crypto_asset.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'crypto_balances_response_results_inner.g.dart';

/// CryptoBalancesResponseResultsInner
///
/// Properties:
/// * [index] - Position in the request array (addresses are not echoed)
/// * [status] 
/// * [isStale] 
/// * [fetchedAt] 
/// * [assets] 
@BuiltValue()
abstract class CryptoBalancesResponseResultsInner implements Built<CryptoBalancesResponseResultsInner, CryptoBalancesResponseResultsInnerBuilder> {
  /// Position in the request array (addresses are not echoed)
  @BuiltValueField(wireName: r'index')
  int get index;

  @BuiltValueField(wireName: r'status')
  CryptoBalancesResponseResultsInnerStatusEnum get status;
  // enum statusEnum {  ok,  invalid_address,  unavailable,  };

  @BuiltValueField(wireName: r'is_stale')
  bool get isStale;

  @BuiltValueField(wireName: r'fetched_at')
  DateTime? get fetchedAt;

  @BuiltValueField(wireName: r'assets')
  BuiltList<CryptoAsset> get assets;

  CryptoBalancesResponseResultsInner._();

  factory CryptoBalancesResponseResultsInner([void updates(CryptoBalancesResponseResultsInnerBuilder b)]) = _$CryptoBalancesResponseResultsInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CryptoBalancesResponseResultsInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CryptoBalancesResponseResultsInner> get serializer => _$CryptoBalancesResponseResultsInnerSerializer();
}

class _$CryptoBalancesResponseResultsInnerSerializer implements PrimitiveSerializer<CryptoBalancesResponseResultsInner> {
  @override
  final Iterable<Type> types = const [CryptoBalancesResponseResultsInner, _$CryptoBalancesResponseResultsInner];

  @override
  final String wireName = r'CryptoBalancesResponseResultsInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CryptoBalancesResponseResultsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'index';
    yield serializers.serialize(
      object.index,
      specifiedType: const FullType(int),
    );
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(CryptoBalancesResponseResultsInnerStatusEnum),
    );
    yield r'is_stale';
    yield serializers.serialize(
      object.isStale,
      specifiedType: const FullType(bool),
    );
    if (object.fetchedAt != null) {
      yield r'fetched_at';
      yield serializers.serialize(
        object.fetchedAt,
        specifiedType: const FullType.nullable(DateTime),
      );
    }
    yield r'assets';
    yield serializers.serialize(
      object.assets,
      specifiedType: const FullType(BuiltList, [FullType(CryptoAsset)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CryptoBalancesResponseResultsInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required CryptoBalancesResponseResultsInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'index':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.index = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(CryptoBalancesResponseResultsInnerStatusEnum),
          ) as CryptoBalancesResponseResultsInnerStatusEnum;
          result.status = valueDes;
          break;
        case r'is_stale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.isStale = valueDes;
          break;
        case r'fetched_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(DateTime),
          ) as DateTime?;
          if (valueDes == null) continue;
          result.fetchedAt = valueDes;
          break;
        case r'assets':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(CryptoAsset)]),
          ) as BuiltList<CryptoAsset>;
          result.assets.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CryptoBalancesResponseResultsInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CryptoBalancesResponseResultsInnerBuilder();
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


class CryptoBalancesResponseResultsInnerStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'ok')
  static const CryptoBalancesResponseResultsInnerStatusEnum ok = _$cryptoBalancesResponseResultsInnerStatusEnum_ok;
  @BuiltValueEnumConst(wireName: r'invalid_address')
  static const CryptoBalancesResponseResultsInnerStatusEnum invalidAddress = _$cryptoBalancesResponseResultsInnerStatusEnum_invalidAddress;
  @BuiltValueEnumConst(wireName: r'unavailable')
  static const CryptoBalancesResponseResultsInnerStatusEnum unavailable = _$cryptoBalancesResponseResultsInnerStatusEnum_unavailable;

  static Serializer<CryptoBalancesResponseResultsInnerStatusEnum> get serializer => _$cryptoBalancesResponseResultsInnerStatusEnumSerializer;

  const CryptoBalancesResponseResultsInnerStatusEnum._(String name): super(name);

  static BuiltSet<CryptoBalancesResponseResultsInnerStatusEnum> get values => _$cryptoBalancesResponseResultsInnerStatusEnumValues;
  static CryptoBalancesResponseResultsInnerStatusEnum valueOf(String name) => _$cryptoBalancesResponseResultsInnerStatusEnumValueOf(name);
}

