// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_push_result.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SyncPushResultStatusEnum _$syncPushResultStatusEnum_applied =
    const SyncPushResultStatusEnum._('applied');
const SyncPushResultStatusEnum _$syncPushResultStatusEnum_stale =
    const SyncPushResultStatusEnum._('stale');
const SyncPushResultStatusEnum _$syncPushResultStatusEnum_rejected =
    const SyncPushResultStatusEnum._('rejected');

SyncPushResultStatusEnum _$syncPushResultStatusEnumValueOf(String name) {
  switch (name) {
    case 'applied':
      return _$syncPushResultStatusEnum_applied;
    case 'stale':
      return _$syncPushResultStatusEnum_stale;
    case 'rejected':
      return _$syncPushResultStatusEnum_rejected;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SyncPushResultStatusEnum> _$syncPushResultStatusEnumValues =
    BuiltSet<SyncPushResultStatusEnum>(const <SyncPushResultStatusEnum>[
  _$syncPushResultStatusEnum_applied,
  _$syncPushResultStatusEnum_stale,
  _$syncPushResultStatusEnum_rejected,
]);

const SyncPushResultReasonEnum _$syncPushResultReasonEnum_clockSkew =
    const SyncPushResultReasonEnum._('clockSkew');
const SyncPushResultReasonEnum _$syncPushResultReasonEnum_invalidFields =
    const SyncPushResultReasonEnum._('invalidFields');

SyncPushResultReasonEnum _$syncPushResultReasonEnumValueOf(String name) {
  switch (name) {
    case 'clockSkew':
      return _$syncPushResultReasonEnum_clockSkew;
    case 'invalidFields':
      return _$syncPushResultReasonEnum_invalidFields;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SyncPushResultReasonEnum> _$syncPushResultReasonEnumValues =
    BuiltSet<SyncPushResultReasonEnum>(const <SyncPushResultReasonEnum>[
  _$syncPushResultReasonEnum_clockSkew,
  _$syncPushResultReasonEnum_invalidFields,
]);

Serializer<SyncPushResultStatusEnum> _$syncPushResultStatusEnumSerializer =
    _$SyncPushResultStatusEnumSerializer();
Serializer<SyncPushResultReasonEnum> _$syncPushResultReasonEnumSerializer =
    _$SyncPushResultReasonEnumSerializer();

class _$SyncPushResultStatusEnumSerializer
    implements PrimitiveSerializer<SyncPushResultStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'applied': 'applied',
    'stale': 'stale',
    'rejected': 'rejected',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'applied': 'applied',
    'stale': 'stale',
    'rejected': 'rejected',
  };

  @override
  final Iterable<Type> types = const <Type>[SyncPushResultStatusEnum];
  @override
  final String wireName = 'SyncPushResultStatusEnum';

  @override
  Object serialize(Serializers serializers, SyncPushResultStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SyncPushResultStatusEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SyncPushResultStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SyncPushResultReasonEnumSerializer
    implements PrimitiveSerializer<SyncPushResultReasonEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'clockSkew': 'clock_skew',
    'invalidFields': 'invalid_fields',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'clock_skew': 'clockSkew',
    'invalid_fields': 'invalidFields',
  };

  @override
  final Iterable<Type> types = const <Type>[SyncPushResultReasonEnum];
  @override
  final String wireName = 'SyncPushResultReasonEnum';

  @override
  Object serialize(Serializers serializers, SyncPushResultReasonEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SyncPushResultReasonEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SyncPushResultReasonEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SyncPushResult extends SyncPushResult {
  @override
  final String id;
  @override
  final SyncPushResultStatusEnum status;
  @override
  final SyncPushResultReasonEnum? reason;
  @override
  final String? serverSeq;

  factory _$SyncPushResult([void Function(SyncPushResultBuilder)? updates]) =>
      (SyncPushResultBuilder()..update(updates))._build();

  _$SyncPushResult._(
      {required this.id, required this.status, this.reason, this.serverSeq})
      : super._();
  @override
  SyncPushResult rebuild(void Function(SyncPushResultBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncPushResultBuilder toBuilder() => SyncPushResultBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncPushResult &&
        id == other.id &&
        status == other.status &&
        reason == other.reason &&
        serverSeq == other.serverSeq;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, reason.hashCode);
    _$hash = $jc(_$hash, serverSeq.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncPushResult')
          ..add('id', id)
          ..add('status', status)
          ..add('reason', reason)
          ..add('serverSeq', serverSeq))
        .toString();
  }
}

class SyncPushResultBuilder
    implements Builder<SyncPushResult, SyncPushResultBuilder> {
  _$SyncPushResult? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  SyncPushResultStatusEnum? _status;
  SyncPushResultStatusEnum? get status => _$this._status;
  set status(SyncPushResultStatusEnum? status) => _$this._status = status;

  SyncPushResultReasonEnum? _reason;
  SyncPushResultReasonEnum? get reason => _$this._reason;
  set reason(SyncPushResultReasonEnum? reason) => _$this._reason = reason;

  String? _serverSeq;
  String? get serverSeq => _$this._serverSeq;
  set serverSeq(String? serverSeq) => _$this._serverSeq = serverSeq;

  SyncPushResultBuilder() {
    SyncPushResult._defaults(this);
  }

  SyncPushResultBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _status = $v.status;
      _reason = $v.reason;
      _serverSeq = $v.serverSeq;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SyncPushResult other) {
    _$v = other as _$SyncPushResult;
  }

  @override
  void update(void Function(SyncPushResultBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncPushResult build() => _build();

  _$SyncPushResult _build() {
    final _$result = _$v ??
        _$SyncPushResult._(
          id: BuiltValueNullFieldError.checkNotNull(
              id, r'SyncPushResult', 'id'),
          status: BuiltValueNullFieldError.checkNotNull(
              status, r'SyncPushResult', 'status'),
          reason: reason,
          serverSeq: serverSeq,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
