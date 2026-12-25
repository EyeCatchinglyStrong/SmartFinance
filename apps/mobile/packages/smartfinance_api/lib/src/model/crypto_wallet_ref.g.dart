// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crypto_wallet_ref.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CryptoWalletRefChainEnum _$cryptoWalletRefChainEnum_evm =
    const CryptoWalletRefChainEnum._('evm');
const CryptoWalletRefChainEnum _$cryptoWalletRefChainEnum_bitcoin =
    const CryptoWalletRefChainEnum._('bitcoin');
const CryptoWalletRefChainEnum _$cryptoWalletRefChainEnum_tron =
    const CryptoWalletRefChainEnum._('tron');

CryptoWalletRefChainEnum _$cryptoWalletRefChainEnumValueOf(String name) {
  switch (name) {
    case 'evm':
      return _$cryptoWalletRefChainEnum_evm;
    case 'bitcoin':
      return _$cryptoWalletRefChainEnum_bitcoin;
    case 'tron':
      return _$cryptoWalletRefChainEnum_tron;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CryptoWalletRefChainEnum> _$cryptoWalletRefChainEnumValues =
    BuiltSet<CryptoWalletRefChainEnum>(const <CryptoWalletRefChainEnum>[
  _$cryptoWalletRefChainEnum_evm,
  _$cryptoWalletRefChainEnum_bitcoin,
  _$cryptoWalletRefChainEnum_tron,
]);

const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_ethereum =
    const CryptoWalletRefNetworkEnum._('ethereum');
const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_arbitrum =
    const CryptoWalletRefNetworkEnum._('arbitrum');
const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_polygon =
    const CryptoWalletRefNetworkEnum._('polygon');
const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_bsc =
    const CryptoWalletRefNetworkEnum._('bsc');
const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_bitcoin =
    const CryptoWalletRefNetworkEnum._('bitcoin');
const CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnum_tron =
    const CryptoWalletRefNetworkEnum._('tron');

CryptoWalletRefNetworkEnum _$cryptoWalletRefNetworkEnumValueOf(String name) {
  switch (name) {
    case 'ethereum':
      return _$cryptoWalletRefNetworkEnum_ethereum;
    case 'arbitrum':
      return _$cryptoWalletRefNetworkEnum_arbitrum;
    case 'polygon':
      return _$cryptoWalletRefNetworkEnum_polygon;
    case 'bsc':
      return _$cryptoWalletRefNetworkEnum_bsc;
    case 'bitcoin':
      return _$cryptoWalletRefNetworkEnum_bitcoin;
    case 'tron':
      return _$cryptoWalletRefNetworkEnum_tron;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CryptoWalletRefNetworkEnum> _$cryptoWalletRefNetworkEnumValues =
    BuiltSet<CryptoWalletRefNetworkEnum>(const <CryptoWalletRefNetworkEnum>[
  _$cryptoWalletRefNetworkEnum_ethereum,
  _$cryptoWalletRefNetworkEnum_arbitrum,
  _$cryptoWalletRefNetworkEnum_polygon,
  _$cryptoWalletRefNetworkEnum_bsc,
  _$cryptoWalletRefNetworkEnum_bitcoin,
  _$cryptoWalletRefNetworkEnum_tron,
]);

Serializer<CryptoWalletRefChainEnum> _$cryptoWalletRefChainEnumSerializer =
    _$CryptoWalletRefChainEnumSerializer();
Serializer<CryptoWalletRefNetworkEnum> _$cryptoWalletRefNetworkEnumSerializer =
    _$CryptoWalletRefNetworkEnumSerializer();

class _$CryptoWalletRefChainEnumSerializer
    implements PrimitiveSerializer<CryptoWalletRefChainEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'evm': 'evm',
    'bitcoin': 'bitcoin',
    'tron': 'tron',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'evm': 'evm',
    'bitcoin': 'bitcoin',
    'tron': 'tron',
  };

  @override
  final Iterable<Type> types = const <Type>[CryptoWalletRefChainEnum];
  @override
  final String wireName = 'CryptoWalletRefChainEnum';

  @override
  Object serialize(Serializers serializers, CryptoWalletRefChainEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CryptoWalletRefChainEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CryptoWalletRefChainEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CryptoWalletRefNetworkEnumSerializer
    implements PrimitiveSerializer<CryptoWalletRefNetworkEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'ethereum': 'ethereum',
    'arbitrum': 'arbitrum',
    'polygon': 'polygon',
    'bsc': 'bsc',
    'bitcoin': 'bitcoin',
    'tron': 'tron',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'ethereum': 'ethereum',
    'arbitrum': 'arbitrum',
    'polygon': 'polygon',
    'bsc': 'bsc',
    'bitcoin': 'bitcoin',
    'tron': 'tron',
  };

  @override
  final Iterable<Type> types = const <Type>[CryptoWalletRefNetworkEnum];
  @override
  final String wireName = 'CryptoWalletRefNetworkEnum';

  @override
  Object serialize(Serializers serializers, CryptoWalletRefNetworkEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CryptoWalletRefNetworkEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CryptoWalletRefNetworkEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CryptoWalletRef extends CryptoWalletRef {
  @override
  final CryptoWalletRefChainEnum chain;
  @override
  final CryptoWalletRefNetworkEnum network;
  @override
  final String address;

  factory _$CryptoWalletRef([void Function(CryptoWalletRefBuilder)? updates]) =>
      (CryptoWalletRefBuilder()..update(updates))._build();

  _$CryptoWalletRef._(
      {required this.chain, required this.network, required this.address})
      : super._();
  @override
  CryptoWalletRef rebuild(void Function(CryptoWalletRefBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CryptoWalletRefBuilder toBuilder() => CryptoWalletRefBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CryptoWalletRef &&
        chain == other.chain &&
        network == other.network &&
        address == other.address;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, chain.hashCode);
    _$hash = $jc(_$hash, network.hashCode);
    _$hash = $jc(_$hash, address.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CryptoWalletRef')
          ..add('chain', chain)
          ..add('network', network)
          ..add('address', address))
        .toString();
  }
}

class CryptoWalletRefBuilder
    implements Builder<CryptoWalletRef, CryptoWalletRefBuilder> {
  _$CryptoWalletRef? _$v;

  CryptoWalletRefChainEnum? _chain;
  CryptoWalletRefChainEnum? get chain => _$this._chain;
  set chain(CryptoWalletRefChainEnum? chain) => _$this._chain = chain;

  CryptoWalletRefNetworkEnum? _network;
  CryptoWalletRefNetworkEnum? get network => _$this._network;
  set network(CryptoWalletRefNetworkEnum? network) => _$this._network = network;

  String? _address;
  String? get address => _$this._address;
  set address(String? address) => _$this._address = address;

  CryptoWalletRefBuilder() {
    CryptoWalletRef._defaults(this);
  }

  CryptoWalletRefBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _chain = $v.chain;
      _network = $v.network;
      _address = $v.address;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CryptoWalletRef other) {
    _$v = other as _$CryptoWalletRef;
  }

  @override
  void update(void Function(CryptoWalletRefBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CryptoWalletRef build() => _build();

  _$CryptoWalletRef _build() {
    final _$result = _$v ??
        _$CryptoWalletRef._(
          chain: BuiltValueNullFieldError.checkNotNull(
              chain, r'CryptoWalletRef', 'chain'),
          network: BuiltValueNullFieldError.checkNotNull(
              network, r'CryptoWalletRef', 'network'),
          address: BuiltValueNullFieldError.checkNotNull(
              address, r'CryptoWalletRef', 'address'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
