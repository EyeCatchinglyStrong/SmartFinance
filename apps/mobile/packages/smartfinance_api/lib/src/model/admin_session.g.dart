// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_session.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminSession extends AdminSession {
  @override
  final String accessToken;
  @override
  final int expiresIn;
  @override
  final bool mustChangePassword;

  factory _$AdminSession([void Function(AdminSessionBuilder)? updates]) =>
      (AdminSessionBuilder()..update(updates))._build();

  _$AdminSession._(
      {required this.accessToken,
      required this.expiresIn,
      required this.mustChangePassword})
      : super._();
  @override
  AdminSession rebuild(void Function(AdminSessionBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminSessionBuilder toBuilder() => AdminSessionBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminSession &&
        accessToken == other.accessToken &&
        expiresIn == other.expiresIn &&
        mustChangePassword == other.mustChangePassword;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, accessToken.hashCode);
    _$hash = $jc(_$hash, expiresIn.hashCode);
    _$hash = $jc(_$hash, mustChangePassword.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminSession')
          ..add('accessToken', accessToken)
          ..add('expiresIn', expiresIn)
          ..add('mustChangePassword', mustChangePassword))
        .toString();
  }
}

class AdminSessionBuilder
    implements Builder<AdminSession, AdminSessionBuilder> {
  _$AdminSession? _$v;

  String? _accessToken;
  String? get accessToken => _$this._accessToken;
  set accessToken(String? accessToken) => _$this._accessToken = accessToken;

  int? _expiresIn;
  int? get expiresIn => _$this._expiresIn;
  set expiresIn(int? expiresIn) => _$this._expiresIn = expiresIn;

  bool? _mustChangePassword;
  bool? get mustChangePassword => _$this._mustChangePassword;
  set mustChangePassword(bool? mustChangePassword) =>
      _$this._mustChangePassword = mustChangePassword;

  AdminSessionBuilder() {
    AdminSession._defaults(this);
  }

  AdminSessionBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _accessToken = $v.accessToken;
      _expiresIn = $v.expiresIn;
      _mustChangePassword = $v.mustChangePassword;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminSession other) {
    _$v = other as _$AdminSession;
  }

  @override
  void update(void Function(AdminSessionBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminSession build() => _build();

  _$AdminSession _build() {
    final _$result = _$v ??
        _$AdminSession._(
          accessToken: BuiltValueNullFieldError.checkNotNull(
              accessToken, r'AdminSession', 'accessToken'),
          expiresIn: BuiltValueNullFieldError.checkNotNull(
              expiresIn, r'AdminSession', 'expiresIn'),
          mustChangePassword: BuiltValueNullFieldError.checkNotNull(
              mustChangePassword, r'AdminSession', 'mustChangePassword'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
