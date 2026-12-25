// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_password_change.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminPasswordChange extends AdminPasswordChange {
  @override
  final String currentPassword;
  @override
  final String newPassword;

  factory _$AdminPasswordChange(
          [void Function(AdminPasswordChangeBuilder)? updates]) =>
      (AdminPasswordChangeBuilder()..update(updates))._build();

  _$AdminPasswordChange._(
      {required this.currentPassword, required this.newPassword})
      : super._();
  @override
  AdminPasswordChange rebuild(
          void Function(AdminPasswordChangeBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminPasswordChangeBuilder toBuilder() =>
      AdminPasswordChangeBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminPasswordChange &&
        currentPassword == other.currentPassword &&
        newPassword == other.newPassword;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, currentPassword.hashCode);
    _$hash = $jc(_$hash, newPassword.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminPasswordChange')
          ..add('currentPassword', currentPassword)
          ..add('newPassword', newPassword))
        .toString();
  }
}

class AdminPasswordChangeBuilder
    implements Builder<AdminPasswordChange, AdminPasswordChangeBuilder> {
  _$AdminPasswordChange? _$v;

  String? _currentPassword;
  String? get currentPassword => _$this._currentPassword;
  set currentPassword(String? currentPassword) =>
      _$this._currentPassword = currentPassword;

  String? _newPassword;
  String? get newPassword => _$this._newPassword;
  set newPassword(String? newPassword) => _$this._newPassword = newPassword;

  AdminPasswordChangeBuilder() {
    AdminPasswordChange._defaults(this);
  }

  AdminPasswordChangeBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _currentPassword = $v.currentPassword;
      _newPassword = $v.newPassword;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminPasswordChange other) {
    _$v = other as _$AdminPasswordChange;
  }

  @override
  void update(void Function(AdminPasswordChangeBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminPasswordChange build() => _build();

  _$AdminPasswordChange _build() {
    final _$result = _$v ??
        _$AdminPasswordChange._(
          currentPassword: BuiltValueNullFieldError.checkNotNull(
              currentPassword, r'AdminPasswordChange', 'currentPassword'),
          newPassword: BuiltValueNullFieldError.checkNotNull(
              newPassword, r'AdminPasswordChange', 'newPassword'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
