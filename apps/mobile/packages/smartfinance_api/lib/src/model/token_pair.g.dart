// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'token_pair.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const TokenPairTokenTypeEnum _$tokenPairTokenTypeEnum_bearer =
    const TokenPairTokenTypeEnum._('bearer');

TokenPairTokenTypeEnum _$tokenPairTokenTypeEnumValueOf(String name) {
  switch (name) {
    case 'bearer':
      return _$tokenPairTokenTypeEnum_bearer;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<TokenPairTokenTypeEnum> _$tokenPairTokenTypeEnumValues =
    BuiltSet<TokenPairTokenTypeEnum>(const <TokenPairTokenTypeEnum>[
  _$tokenPairTokenTypeEnum_bearer,
]);

Serializer<TokenPairTokenTypeEnum> _$tokenPairTokenTypeEnumSerializer =
    _$TokenPairTokenTypeEnumSerializer();

class _$TokenPairTokenTypeEnumSerializer
    implements PrimitiveSerializer<TokenPairTokenTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'bearer': 'Bearer',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'Bearer': 'bearer',
  };

  @override
  final Iterable<Type> types = const <Type>[TokenPairTokenTypeEnum];
  @override
  final String wireName = 'TokenPairTokenTypeEnum';

  @override
  Object serialize(Serializers serializers, TokenPairTokenTypeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  TokenPairTokenTypeEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      TokenPairTokenTypeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$TokenPair extends TokenPair {
  @override
  final String accessToken;
  @override
  final TokenPairTokenTypeEnum tokenType;
  @override
  final int expiresIn;
  @override
  final String refreshToken;

  factory _$TokenPair([void Function(TokenPairBuilder)? updates]) =>
      (TokenPairBuilder()..update(updates))._build();

  _$TokenPair._(
      {required this.accessToken,
      required this.tokenType,
      required this.expiresIn,
      required this.refreshToken})
      : super._();
  @override
  TokenPair rebuild(void Function(TokenPairBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TokenPairBuilder toBuilder() => TokenPairBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TokenPair &&
        accessToken == other.accessToken &&
        tokenType == other.tokenType &&
        expiresIn == other.expiresIn &&
        refreshToken == other.refreshToken;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, accessToken.hashCode);
    _$hash = $jc(_$hash, tokenType.hashCode);
    _$hash = $jc(_$hash, expiresIn.hashCode);
    _$hash = $jc(_$hash, refreshToken.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TokenPair')
          ..add('accessToken', accessToken)
          ..add('tokenType', tokenType)
          ..add('expiresIn', expiresIn)
          ..add('refreshToken', refreshToken))
        .toString();
  }
}

class TokenPairBuilder implements Builder<TokenPair, TokenPairBuilder> {
  _$TokenPair? _$v;

  String? _accessToken;
  String? get accessToken => _$this._accessToken;
  set accessToken(String? accessToken) => _$this._accessToken = accessToken;

  TokenPairTokenTypeEnum? _tokenType;
  TokenPairTokenTypeEnum? get tokenType => _$this._tokenType;
  set tokenType(TokenPairTokenTypeEnum? tokenType) =>
      _$this._tokenType = tokenType;

  int? _expiresIn;
  int? get expiresIn => _$this._expiresIn;
  set expiresIn(int? expiresIn) => _$this._expiresIn = expiresIn;

  String? _refreshToken;
  String? get refreshToken => _$this._refreshToken;
  set refreshToken(String? refreshToken) => _$this._refreshToken = refreshToken;

  TokenPairBuilder() {
    TokenPair._defaults(this);
  }

  TokenPairBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _accessToken = $v.accessToken;
      _tokenType = $v.tokenType;
      _expiresIn = $v.expiresIn;
      _refreshToken = $v.refreshToken;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TokenPair other) {
    _$v = other as _$TokenPair;
  }

  @override
  void update(void Function(TokenPairBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TokenPair build() => _build();

  _$TokenPair _build() {
    final _$result = _$v ??
        _$TokenPair._(
          accessToken: BuiltValueNullFieldError.checkNotNull(
              accessToken, r'TokenPair', 'accessToken'),
          tokenType: BuiltValueNullFieldError.checkNotNull(
              tokenType, r'TokenPair', 'tokenType'),
          expiresIn: BuiltValueNullFieldError.checkNotNull(
              expiresIn, r'TokenPair', 'expiresIn'),
          refreshToken: BuiltValueNullFieldError.checkNotNull(
              refreshToken, r'TokenPair', 'refreshToken'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
