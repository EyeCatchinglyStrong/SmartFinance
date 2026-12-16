// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verify_otp_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$VerifyOtpResponse extends VerifyOtpResponse {
  @override
  final Me user;
  @override
  final TokenPair tokens;
  @override
  final bool isNewUser;

  factory _$VerifyOtpResponse(
          [void Function(VerifyOtpResponseBuilder)? updates]) =>
      (VerifyOtpResponseBuilder()..update(updates))._build();

  _$VerifyOtpResponse._(
      {required this.user, required this.tokens, required this.isNewUser})
      : super._();
  @override
  VerifyOtpResponse rebuild(void Function(VerifyOtpResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VerifyOtpResponseBuilder toBuilder() =>
      VerifyOtpResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VerifyOtpResponse &&
        user == other.user &&
        tokens == other.tokens &&
        isNewUser == other.isNewUser;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, user.hashCode);
    _$hash = $jc(_$hash, tokens.hashCode);
    _$hash = $jc(_$hash, isNewUser.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VerifyOtpResponse')
          ..add('user', user)
          ..add('tokens', tokens)
          ..add('isNewUser', isNewUser))
        .toString();
  }
}

class VerifyOtpResponseBuilder
    implements Builder<VerifyOtpResponse, VerifyOtpResponseBuilder> {
  _$VerifyOtpResponse? _$v;

  MeBuilder? _user;
  MeBuilder get user => _$this._user ??= MeBuilder();
  set user(MeBuilder? user) => _$this._user = user;

  TokenPairBuilder? _tokens;
  TokenPairBuilder get tokens => _$this._tokens ??= TokenPairBuilder();
  set tokens(TokenPairBuilder? tokens) => _$this._tokens = tokens;

  bool? _isNewUser;
  bool? get isNewUser => _$this._isNewUser;
  set isNewUser(bool? isNewUser) => _$this._isNewUser = isNewUser;

  VerifyOtpResponseBuilder() {
    VerifyOtpResponse._defaults(this);
  }

  VerifyOtpResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _user = $v.user.toBuilder();
      _tokens = $v.tokens.toBuilder();
      _isNewUser = $v.isNewUser;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VerifyOtpResponse other) {
    _$v = other as _$VerifyOtpResponse;
  }

  @override
  void update(void Function(VerifyOtpResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VerifyOtpResponse build() => _build();

  _$VerifyOtpResponse _build() {
    _$VerifyOtpResponse _$result;
    try {
      _$result = _$v ??
          _$VerifyOtpResponse._(
            user: user.build(),
            tokens: tokens.build(),
            isNewUser: BuiltValueNullFieldError.checkNotNull(
                isNewUser, r'VerifyOtpResponse', 'isNewUser'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'user';
        user.build();
        _$failedField = 'tokens';
        tokens.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'VerifyOtpResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
