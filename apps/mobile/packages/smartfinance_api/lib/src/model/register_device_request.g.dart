// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'register_device_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const RegisterDeviceRequestPlatformEnum
    _$registerDeviceRequestPlatformEnum_android =
    const RegisterDeviceRequestPlatformEnum._('android');

RegisterDeviceRequestPlatformEnum _$registerDeviceRequestPlatformEnumValueOf(
    String name) {
  switch (name) {
    case 'android':
      return _$registerDeviceRequestPlatformEnum_android;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<RegisterDeviceRequestPlatformEnum>
    _$registerDeviceRequestPlatformEnumValues = BuiltSet<
        RegisterDeviceRequestPlatformEnum>(const <RegisterDeviceRequestPlatformEnum>[
  _$registerDeviceRequestPlatformEnum_android,
]);

Serializer<RegisterDeviceRequestPlatformEnum>
    _$registerDeviceRequestPlatformEnumSerializer =
    _$RegisterDeviceRequestPlatformEnumSerializer();

class _$RegisterDeviceRequestPlatformEnumSerializer
    implements PrimitiveSerializer<RegisterDeviceRequestPlatformEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'android': 'android',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'android': 'android',
  };

  @override
  final Iterable<Type> types = const <Type>[RegisterDeviceRequestPlatformEnum];
  @override
  final String wireName = 'RegisterDeviceRequestPlatformEnum';

  @override
  Object serialize(
          Serializers serializers, RegisterDeviceRequestPlatformEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  RegisterDeviceRequestPlatformEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      RegisterDeviceRequestPlatformEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$RegisterDeviceRequest extends RegisterDeviceRequest {
  @override
  final String publicKey;
  @override
  final String nonce;
  @override
  final String signature;
  @override
  final RegisterDeviceRequestPlatformEnum platform;
  @override
  final String appVersion;

  factory _$RegisterDeviceRequest(
          [void Function(RegisterDeviceRequestBuilder)? updates]) =>
      (RegisterDeviceRequestBuilder()..update(updates))._build();

  _$RegisterDeviceRequest._(
      {required this.publicKey,
      required this.nonce,
      required this.signature,
      required this.platform,
      required this.appVersion})
      : super._();
  @override
  RegisterDeviceRequest rebuild(
          void Function(RegisterDeviceRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  RegisterDeviceRequestBuilder toBuilder() =>
      RegisterDeviceRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is RegisterDeviceRequest &&
        publicKey == other.publicKey &&
        nonce == other.nonce &&
        signature == other.signature &&
        platform == other.platform &&
        appVersion == other.appVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, publicKey.hashCode);
    _$hash = $jc(_$hash, nonce.hashCode);
    _$hash = $jc(_$hash, signature.hashCode);
    _$hash = $jc(_$hash, platform.hashCode);
    _$hash = $jc(_$hash, appVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'RegisterDeviceRequest')
          ..add('publicKey', publicKey)
          ..add('nonce', nonce)
          ..add('signature', signature)
          ..add('platform', platform)
          ..add('appVersion', appVersion))
        .toString();
  }
}

class RegisterDeviceRequestBuilder
    implements Builder<RegisterDeviceRequest, RegisterDeviceRequestBuilder> {
  _$RegisterDeviceRequest? _$v;

  String? _publicKey;
  String? get publicKey => _$this._publicKey;
  set publicKey(String? publicKey) => _$this._publicKey = publicKey;

  String? _nonce;
  String? get nonce => _$this._nonce;
  set nonce(String? nonce) => _$this._nonce = nonce;

  String? _signature;
  String? get signature => _$this._signature;
  set signature(String? signature) => _$this._signature = signature;

  RegisterDeviceRequestPlatformEnum? _platform;
  RegisterDeviceRequestPlatformEnum? get platform => _$this._platform;
  set platform(RegisterDeviceRequestPlatformEnum? platform) =>
      _$this._platform = platform;

  String? _appVersion;
  String? get appVersion => _$this._appVersion;
  set appVersion(String? appVersion) => _$this._appVersion = appVersion;

  RegisterDeviceRequestBuilder() {
    RegisterDeviceRequest._defaults(this);
  }

  RegisterDeviceRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _publicKey = $v.publicKey;
      _nonce = $v.nonce;
      _signature = $v.signature;
      _platform = $v.platform;
      _appVersion = $v.appVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(RegisterDeviceRequest other) {
    _$v = other as _$RegisterDeviceRequest;
  }

  @override
  void update(void Function(RegisterDeviceRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  RegisterDeviceRequest build() => _build();

  _$RegisterDeviceRequest _build() {
    final _$result = _$v ??
        _$RegisterDeviceRequest._(
          publicKey: BuiltValueNullFieldError.checkNotNull(
              publicKey, r'RegisterDeviceRequest', 'publicKey'),
          nonce: BuiltValueNullFieldError.checkNotNull(
              nonce, r'RegisterDeviceRequest', 'nonce'),
          signature: BuiltValueNullFieldError.checkNotNull(
              signature, r'RegisterDeviceRequest', 'signature'),
          platform: BuiltValueNullFieldError.checkNotNull(
              platform, r'RegisterDeviceRequest', 'platform'),
          appVersion: BuiltValueNullFieldError.checkNotNull(
              appVersion, r'RegisterDeviceRequest', 'appVersion'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
