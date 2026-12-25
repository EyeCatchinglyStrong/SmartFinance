// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_record.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

abstract class SyncRecordBuilder {
  void replace(SyncRecord other);
  void update(void Function(SyncRecordBuilder) updates);
  SyncTable? get table;
  set table(SyncTable? table);

  String? get id;
  set id(String? id);

  int? get version;
  set version(int? version);

  DateTime? get updatedAt;
  set updatedAt(DateTime? updatedAt);

  DateTime? get deletedAt;
  set deletedAt(DateTime? deletedAt);

  MapBuilder<String, JsonObject?> get fields;
  set fields(MapBuilder<String, JsonObject?>? fields);
}

class _$$SyncRecord extends $SyncRecord {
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

  factory _$$SyncRecord([void Function($SyncRecordBuilder)? updates]) =>
      ($SyncRecordBuilder()..update(updates))._build();

  _$$SyncRecord._(
      {required this.table,
      required this.id,
      required this.version,
      required this.updatedAt,
      this.deletedAt,
      required this.fields})
      : super._();
  @override
  $SyncRecord rebuild(void Function($SyncRecordBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  $SyncRecordBuilder toBuilder() => $SyncRecordBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is $SyncRecord &&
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
    return (newBuiltValueToStringHelper(r'$SyncRecord')
          ..add('table', table)
          ..add('id', id)
          ..add('version', version)
          ..add('updatedAt', updatedAt)
          ..add('deletedAt', deletedAt)
          ..add('fields', fields))
        .toString();
  }
}

class $SyncRecordBuilder
    implements Builder<$SyncRecord, $SyncRecordBuilder>, SyncRecordBuilder {
  _$$SyncRecord? _$v;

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

  $SyncRecordBuilder() {
    $SyncRecord._defaults(this);
  }

  $SyncRecordBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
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
  void replace(covariant $SyncRecord other) {
    _$v = other as _$$SyncRecord;
  }

  @override
  void update(void Function($SyncRecordBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  $SyncRecord build() => _build();

  _$$SyncRecord _build() {
    _$$SyncRecord _$result;
    try {
      _$result = _$v ??
          _$$SyncRecord._(
            table: BuiltValueNullFieldError.checkNotNull(
                table, r'$SyncRecord', 'table'),
            id: BuiltValueNullFieldError.checkNotNull(id, r'$SyncRecord', 'id'),
            version: BuiltValueNullFieldError.checkNotNull(
                version, r'$SyncRecord', 'version'),
            updatedAt: BuiltValueNullFieldError.checkNotNull(
                updatedAt, r'$SyncRecord', 'updatedAt'),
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
            r'$SyncRecord', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
