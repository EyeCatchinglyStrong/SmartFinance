// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_challenge.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DeviceChallenge extends DeviceChallenge {
  @override
  final String nonce;
  @override
  final DateTime expiresAt;

  factory _$DeviceChallenge([void Function(DeviceChallengeBuilder)? updates]) =>
      (DeviceChallengeBuilder()..update(updates))._build();

  _$DeviceChallenge._({required this.nonce, required this.expiresAt})
      : super._();
  @override
  DeviceChallenge rebuild(void Function(DeviceChallengeBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DeviceChallengeBuilder toBuilder() => DeviceChallengeBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DeviceChallenge &&
        nonce == other.nonce &&
        expiresAt == other.expiresAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, nonce.hashCode);
    _$hash = $jc(_$hash, expiresAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DeviceChallenge')
          ..add('nonce', nonce)
          ..add('expiresAt', expiresAt))
        .toString();
  }
}

class DeviceChallengeBuilder
    implements Builder<DeviceChallenge, DeviceChallengeBuilder> {
  _$DeviceChallenge? _$v;

  String? _nonce;
  String? get nonce => _$this._nonce;
  set nonce(String? nonce) => _$this._nonce = nonce;

  DateTime? _expiresAt;
  DateTime? get expiresAt => _$this._expiresAt;
  set expiresAt(DateTime? expiresAt) => _$this._expiresAt = expiresAt;

  DeviceChallengeBuilder() {
    DeviceChallenge._defaults(this);
  }

  DeviceChallengeBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _nonce = $v.nonce;
      _expiresAt = $v.expiresAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DeviceChallenge other) {
    _$v = other as _$DeviceChallenge;
  }

  @override
  void update(void Function(DeviceChallengeBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DeviceChallenge build() => _build();

  _$DeviceChallenge _build() {
    final _$result = _$v ??
        _$DeviceChallenge._(
          nonce: BuiltValueNullFieldError.checkNotNull(
              nonce, r'DeviceChallenge', 'nonce'),
          expiresAt: BuiltValueNullFieldError.checkNotNull(
              expiresAt, r'DeviceChallenge', 'expiresAt'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
