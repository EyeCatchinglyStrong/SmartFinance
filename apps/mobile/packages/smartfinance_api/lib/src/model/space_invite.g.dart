// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_invite.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceInvite extends SpaceInvite {
  @override
  final String inviteCode;
  @override
  final DateTime inviteExpiresAt;

  factory _$SpaceInvite([void Function(SpaceInviteBuilder)? updates]) =>
      (SpaceInviteBuilder()..update(updates))._build();

  _$SpaceInvite._({required this.inviteCode, required this.inviteExpiresAt})
      : super._();
  @override
  SpaceInvite rebuild(void Function(SpaceInviteBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceInviteBuilder toBuilder() => SpaceInviteBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceInvite &&
        inviteCode == other.inviteCode &&
        inviteExpiresAt == other.inviteExpiresAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, inviteCode.hashCode);
    _$hash = $jc(_$hash, inviteExpiresAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceInvite')
          ..add('inviteCode', inviteCode)
          ..add('inviteExpiresAt', inviteExpiresAt))
        .toString();
  }
}

class SpaceInviteBuilder implements Builder<SpaceInvite, SpaceInviteBuilder> {
  _$SpaceInvite? _$v;

  String? _inviteCode;
  String? get inviteCode => _$this._inviteCode;
  set inviteCode(String? inviteCode) => _$this._inviteCode = inviteCode;

  DateTime? _inviteExpiresAt;
  DateTime? get inviteExpiresAt => _$this._inviteExpiresAt;
  set inviteExpiresAt(DateTime? inviteExpiresAt) =>
      _$this._inviteExpiresAt = inviteExpiresAt;

  SpaceInviteBuilder() {
    SpaceInvite._defaults(this);
  }

  SpaceInviteBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _inviteCode = $v.inviteCode;
      _inviteExpiresAt = $v.inviteExpiresAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceInvite other) {
    _$v = other as _$SpaceInvite;
  }

  @override
  void update(void Function(SpaceInviteBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceInvite build() => _build();

  _$SpaceInvite _build() {
    final _$result = _$v ??
        _$SpaceInvite._(
          inviteCode: BuiltValueNullFieldError.checkNotNull(
              inviteCode, r'SpaceInvite', 'inviteCode'),
          inviteExpiresAt: BuiltValueNullFieldError.checkNotNull(
              inviteExpiresAt, r'SpaceInvite', 'inviteExpiresAt'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
