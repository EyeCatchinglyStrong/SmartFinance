// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_pulled_record.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SyncPulledRecord extends SyncPulledRecord {
  @override
  final String serverSeq;
  @override
  final SyncTable table;
  @override
  final String id;
  @override
  final int version;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;
  @override
  final BuiltMap<String, JsonObject?> fields;

  factory _$SyncPulledRecord(
          [void Function(SyncPulledRecordBuilder)? updates]) =>
      (SyncPulledRecordBuilder()..update(updates))._build();

  _$SyncPulledRecord._(
      {required this.serverSeq,
      required this.table,
      required this.id,
      required this.version,
      required this.updatedAt,
      this.deletedAt,
      required this.fields})
      : super._();
  @override
  SyncPulledRecord rebuild(void Function(SyncPulledRecordBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncPulledRecordBuilder toBuilder() =>
      SyncPulledRecordBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncPulledRecord &&
        serverSeq == other.serverSeq &&
        table == other.table &&
        id == other.id &&
        version == other.version &&
        updatedAt == other.updatedAt &&
        deletedAt == other.deletedAt &&
        fields == other.fields;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, serverSeq.hashCode);
    _$hash = $jc(_$hash, table.hashCode);
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, updatedAt.hashCode);
    _$hash = $jc(_$hash, deletedAt.hashCode);
    _$hash = $jc(_$hash, fields.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncPulledRecord')
          ..add('serverSeq', serverSeq)
          ..add('table', table)
          ..add('id', id)
          ..add('version', version)
          ..add('updatedAt', updatedAt)
          ..add('deletedAt', deletedAt)
          ..add('fields', fields))
        .toString();
  }
}

class SyncPulledRecordBuilder
    implements
        Builder<SyncPulledRecord, SyncPulledRecordBuilder>,
        SyncRecordBuilder {
  _$SyncPulledRecord? _$v;

  String? _serverSeq;
  String? get serverSeq => _$this._serverSeq;
  set serverSeq(covariant String? serverSeq) => _$this._serverSeq = serverSeq;

  SyncTable? _table;
  SyncTable? get table => _$this._table;
  set table(covariant SyncTable? table) => _$this._table = table;

  String? _id;
  String? get id => _$this._id;
  set id(covariant String? id) => _$this._id = id;

  int? _version;
  int? get version => _$this._version;
  set version(covariant int? version) => _$this._version = version;

  DateTime? _updatedAt;
  DateTime? get updatedAt => _$this._updatedAt;
  set updatedAt(covariant DateTime? updatedAt) => _$this._updatedAt = updatedAt;

  DateTime? _deletedAt;
  DateTime? get deletedAt => _$this._deletedAt;
  set deletedAt(covariant DateTime? deletedAt) => _$this._deletedAt = deletedAt;

  MapBuilder<String, JsonObject?>? _fields;
  MapBuilder<String, JsonObject?> get fields =>
      _$this._fields ??= MapBuilder<String, JsonObject?>();
  set fields(covariant MapBuilder<String, JsonObject?>? fields) =>
      _$this._fields = fields;

  SyncPulledRecordBuilder() {
    SyncPulledRecord._defaults(this);
  }

  SyncPulledRecordBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _serverSeq = $v.serverSeq;
      _table = $v.table;
      _id = $v.id;
      _version = $v.version;
      _updatedAt = $v.updatedAt;
      _deletedAt = $v.deletedAt;
      _fields = $v.fields.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant SyncPulledRecord other) {
    _$v = other as _$SyncPulledRecord;
  }

  @override
  void update(void Function(SyncPulledRecordBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncPulledRecord build() => _build();

  _$SyncPulledRecord _build() {
    _$SyncPulledRecord _$result;
    try {
      _$result = _$v ??
          _$SyncPulledRecord._(
            serverSeq: BuiltValueNullFieldError.checkNotNull(
                serverSeq, r'SyncPulledRecord', 'serverSeq'),
            table: BuiltValueNullFieldError.checkNotNull(
                table, r'SyncPulledRecord', 'table'),
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'SyncPulledRecord', 'id'),
            version: BuiltValueNullFieldError.checkNotNull(
                version, r'SyncPulledRecord', 'version'),
            updatedAt: BuiltValueNullFieldError.checkNotNull(
                updatedAt, r'SyncPulledRecord', 'updatedAt'),
            deletedAt: deletedAt,
            fields: fields.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'fields';
        fields.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SyncPulledRecord', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
