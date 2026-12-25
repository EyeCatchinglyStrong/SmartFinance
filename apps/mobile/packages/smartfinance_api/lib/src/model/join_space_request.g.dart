// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_space_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$JoinSpaceRequest extends JoinSpaceRequest {
  @override
  final String inviteCode;
  @override
  final String nickname;
  @override
  final String? claimMemberId;

  factory _$JoinSpaceRequest(
          [void Function(JoinSpaceRequestBuilder)? updates]) =>
      (JoinSpaceRequestBuilder()..update(updates))._build();

  _$JoinSpaceRequest._(
      {required this.inviteCode, required this.nickname, this.claimMemberId})
      : super._();
  @override
  JoinSpaceRequest rebuild(void Function(JoinSpaceRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  JoinSpaceRequestBuilder toBuilder() =>
      JoinSpaceRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is JoinSpaceRequest &&
        inviteCode == other.inviteCode &&
        nickname == other.nickname &&
        claimMemberId == other.claimMemberId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, inviteCode.hashCode);
    _$hash = $jc(_$hash, nickname.hashCode);
    _$hash = $jc(_$hash, claimMemberId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'JoinSpaceRequest')
          ..add('inviteCode', inviteCode)
          ..add('nickname', nickname)
          ..add('claimMemberId', claimMemberId))
        .toString();
  }
}

class JoinSpaceRequestBuilder
    implements Builder<JoinSpaceRequest, JoinSpaceRequestBuilder> {
  _$JoinSpaceRequest? _$v;

  String? _inviteCode;
  String? get inviteCode => _$this._inviteCode;
  set inviteCode(String? inviteCode) => _$this._inviteCode = inviteCode;

  String? _nickname;
  String? get nickname => _$this._nickname;
  set nickname(String? nickname) => _$this._nickname = nickname;

  String? _claimMemberId;
  String? get claimMemberId => _$this._claimMemberId;
  set claimMemberId(String? claimMemberId) =>
      _$this._claimMemberId = claimMemberId;

  JoinSpaceRequestBuilder() {
    JoinSpaceRequest._defaults(this);
  }

  JoinSpaceRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _inviteCode = $v.inviteCode;
      _nickname = $v.nickname;
      _claimMemberId = $v.claimMemberId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(JoinSpaceRequest other) {
    _$v = other as _$JoinSpaceRequest;
  }

  @override
  void update(void Function(JoinSpaceRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  JoinSpaceRequest build() => _build();

  _$JoinSpaceRequest _build() {
    final _$result = _$v ??
        _$JoinSpaceRequest._(
          inviteCode: BuiltValueNullFieldError.checkNotNull(
              inviteCode, r'JoinSpaceRequest', 'inviteCode'),
          nickname: BuiltValueNullFieldError.checkNotNull(
              nickname, r'JoinSpaceRequest', 'nickname'),
          claimMemberId: claimMemberId,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
