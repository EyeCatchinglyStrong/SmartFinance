// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_status.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SyncStatus extends SyncStatus {
  @override
  final bool hasReplica;
  @override
  final int recordCount;
  @override
  final DateTime? lastPushAt;
  @override
  final int syncingDevices30d;
  @override
  final String serverCursor;

  factory _$SyncStatus([void Function(SyncStatusBuilder)? updates]) =>
      (SyncStatusBuilder()..update(updates))._build();

  _$SyncStatus._(
      {required this.hasReplica,
      required this.recordCount,
      this.lastPushAt,
      required this.syncingDevices30d,
      required this.serverCursor})
      : super._();
  @override
  SyncStatus rebuild(void Function(SyncStatusBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncStatusBuilder toBuilder() => SyncStatusBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncStatus &&
        hasReplica == other.hasReplica &&
        recordCount == other.recordCount &&
        lastPushAt == other.lastPushAt &&
        syncingDevices30d == other.syncingDevices30d &&
        serverCursor == other.serverCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, hasReplica.hashCode);
    _$hash = $jc(_$hash, recordCount.hashCode);
    _$hash = $jc(_$hash, lastPushAt.hashCode);
    _$hash = $jc(_$hash, syncingDevices30d.hashCode);
    _$hash = $jc(_$hash, serverCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncStatus')
          ..add('hasReplica', hasReplica)
          ..add('recordCount', recordCount)
          ..add('lastPushAt', lastPushAt)
          ..add('syncingDevices30d', syncingDevices30d)
          ..add('serverCursor', serverCursor))
        .toString();
  }
}

class SyncStatusBuilder implements Builder<SyncStatus, SyncStatusBuilder> {
  _$SyncStatus? _$v;

  bool? _hasReplica;
  bool? get hasReplica => _$this._hasReplica;
  set hasReplica(bool? hasReplica) => _$this._hasReplica = hasReplica;

  int? _recordCount;
  int? get recordCount => _$this._recordCount;
  set recordCount(int? recordCount) => _$this._recordCount = recordCount;

  DateTime? _lastPushAt;
  DateTime? get lastPushAt => _$this._lastPushAt;
  set lastPushAt(DateTime? lastPushAt) => _$this._lastPushAt = lastPushAt;

  int? _syncingDevices30d;
  int? get syncingDevices30d => _$this._syncingDevices30d;
  set syncingDevices30d(int? syncingDevices30d) =>
      _$this._syncingDevices30d = syncingDevices30d;

  String? _serverCursor;
  String? get serverCursor => _$this._serverCursor;
  set serverCursor(String? serverCursor) => _$this._serverCursor = serverCursor;

  SyncStatusBuilder() {
    SyncStatus._defaults(this);
  }

  SyncStatusBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _hasReplica = $v.hasReplica;
      _recordCount = $v.recordCount;
      _lastPushAt = $v.lastPushAt;
      _syncingDevices30d = $v.syncingDevices30d;
      _serverCursor = $v.serverCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SyncStatus other) {
    _$v = other as _$SyncStatus;
  }

  @override
  void update(void Function(SyncStatusBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncStatus build() => _build();

  _$SyncStatus _build() {
    final _$result = _$v ??
        _$SyncStatus._(
          hasReplica: BuiltValueNullFieldError.checkNotNull(
              hasReplica, r'SyncStatus', 'hasReplica'),
          recordCount: BuiltValueNullFieldError.checkNotNull(
              recordCount, r'SyncStatus', 'recordCount'),
          lastPushAt: lastPushAt,
          syncingDevices30d: BuiltValueNullFieldError.checkNotNull(
              syncingDevices30d, r'SyncStatus', 'syncingDevices30d'),
          serverCursor: BuiltValueNullFieldError.checkNotNull(
              serverCursor, r'SyncStatus', 'serverCursor'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
