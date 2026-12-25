// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_stats.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminStats extends AdminStats {
  @override
  final int usersTotal;
  @override
  final int devicesGuest;
  @override
  final int devicesLinked;
  @override
  final int otpSent24h;
  @override
  final int otpFailed24h;
  @override
  final DateTime generatedAt;

  factory _$AdminStats([void Function(AdminStatsBuilder)? updates]) =>
      (AdminStatsBuilder()..update(updates))._build();

  _$AdminStats._(
      {required this.usersTotal,
      required this.devicesGuest,
      required this.devicesLinked,
      required this.otpSent24h,
      required this.otpFailed24h,
      required this.generatedAt})
      : super._();
  @override
  AdminStats rebuild(void Function(AdminStatsBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminStatsBuilder toBuilder() => AdminStatsBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminStats &&
        usersTotal == other.usersTotal &&
        devicesGuest == other.devicesGuest &&
        devicesLinked == other.devicesLinked &&
        otpSent24h == other.otpSent24h &&
        otpFailed24h == other.otpFailed24h &&
        generatedAt == other.generatedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, usersTotal.hashCode);
    _$hash = $jc(_$hash, devicesGuest.hashCode);
    _$hash = $jc(_$hash, devicesLinked.hashCode);
    _$hash = $jc(_$hash, otpSent24h.hashCode);
    _$hash = $jc(_$hash, otpFailed24h.hashCode);
    _$hash = $jc(_$hash, generatedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminStats')
          ..add('usersTotal', usersTotal)
          ..add('devicesGuest', devicesGuest)
          ..add('devicesLinked', devicesLinked)
          ..add('otpSent24h', otpSent24h)
          ..add('otpFailed24h', otpFailed24h)
          ..add('generatedAt', generatedAt))
        .toString();
  }
}

class AdminStatsBuilder implements Builder<AdminStats, AdminStatsBuilder> {
  _$AdminStats? _$v;

  int? _usersTotal;
  int? get usersTotal => _$this._usersTotal;
  set usersTotal(int? usersTotal) => _$this._usersTotal = usersTotal;

  int? _devicesGuest;
  int? get devicesGuest => _$this._devicesGuest;
  set devicesGuest(int? devicesGuest) => _$this._devicesGuest = devicesGuest;

  int? _devicesLinked;
  int? get devicesLinked => _$this._devicesLinked;
  set devicesLinked(int? devicesLinked) =>
      _$this._devicesLinked = devicesLinked;

  int? _otpSent24h;
  int? get otpSent24h => _$this._otpSent24h;
  set otpSent24h(int? otpSent24h) => _$this._otpSent24h = otpSent24h;

  int? _otpFailed24h;
  int? get otpFailed24h => _$this._otpFailed24h;
  set otpFailed24h(int? otpFailed24h) => _$this._otpFailed24h = otpFailed24h;

  DateTime? _generatedAt;
  DateTime? get generatedAt => _$this._generatedAt;
  set generatedAt(DateTime? generatedAt) => _$this._generatedAt = generatedAt;

  AdminStatsBuilder() {
    AdminStats._defaults(this);
  }

  AdminStatsBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _usersTotal = $v.usersTotal;
      _devicesGuest = $v.devicesGuest;
      _devicesLinked = $v.devicesLinked;
      _otpSent24h = $v.otpSent24h;
      _otpFailed24h = $v.otpFailed24h;
      _generatedAt = $v.generatedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminStats other) {
    _$v = other as _$AdminStats;
  }

  @override
  void update(void Function(AdminStatsBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminStats build() => _build();

  _$AdminStats _build() {
    final _$result = _$v ??
        _$AdminStats._(
          usersTotal: BuiltValueNullFieldError.checkNotNull(
              usersTotal, r'AdminStats', 'usersTotal'),
          devicesGuest: BuiltValueNullFieldError.checkNotNull(
              devicesGuest, r'AdminStats', 'devicesGuest'),
          devicesLinked: BuiltValueNullFieldError.checkNotNull(
              devicesLinked, r'AdminStats', 'devicesLinked'),
          otpSent24h: BuiltValueNullFieldError.checkNotNull(
              otpSent24h, r'AdminStats', 'otpSent24h'),
          otpFailed24h: BuiltValueNullFieldError.checkNotNull(
              otpFailed24h, r'AdminStats', 'otpFailed24h'),
          generatedAt: BuiltValueNullFieldError.checkNotNull(
              generatedAt, r'AdminStats', 'generatedAt'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
