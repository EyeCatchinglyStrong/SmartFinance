// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_push_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SyncPushRequest extends SyncPushRequest {
  @override
  final String deviceId;
  @override
  final BuiltList<SyncRecord> records;

  factory _$SyncPushRequest([void Function(SyncPushRequestBuilder)? updates]) =>
      (SyncPushRequestBuilder()..update(updates))._build();

  _$SyncPushRequest._({required this.deviceId, required this.records})
      : super._();
  @override
  SyncPushRequest rebuild(void Function(SyncPushRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncPushRequestBuilder toBuilder() => SyncPushRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncPushRequest &&
        deviceId == other.deviceId &&
        records == other.records;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, deviceId.hashCode);
    _$hash = $jc(_$hash, records.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncPushRequest')
          ..add('deviceId', deviceId)
          ..add('records', records))
        .toString();
  }
}

class SyncPushRequestBuilder
    implements Builder<SyncPushRequest, SyncPushRequestBuilder> {
  _$SyncPushRequest? _$v;

  String? _deviceId;
  String? get deviceId => _$this._deviceId;
  set deviceId(String? deviceId) => _$this._deviceId = deviceId;

  ListBuilder<SyncRecord>? _records;
  ListBuilder<SyncRecord> get records =>
      _$this._records ??= ListBuilder<SyncRecord>();
  set records(ListBuilder<SyncRecord>? records) => _$this._records = records;

  SyncPushRequestBuilder() {
    SyncPushRequest._defaults(this);
  }

  SyncPushRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _deviceId = $v.deviceId;
      _records = $v.records.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SyncPushRequest other) {
    _$v = other as _$SyncPushRequest;
  }

  @override
  void update(void Function(SyncPushRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncPushRequest build() => _build();

  _$SyncPushRequest _build() {
    _$SyncPushRequest _$result;
    try {
      _$result = _$v ??
          _$SyncPushRequest._(
            deviceId: BuiltValueNullFieldError.checkNotNull(
                deviceId, r'SyncPushRequest', 'deviceId'),
            records: records.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'records';
        records.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SyncPushRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
