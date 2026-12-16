// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_pull_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SyncPullResponse extends SyncPullResponse {
  @override
  final BuiltList<SyncPulledRecord> records;
  @override
  final String nextCursor;
  @override
  final bool hasMore;

  factory _$SyncPullResponse(
          [void Function(SyncPullResponseBuilder)? updates]) =>
      (SyncPullResponseBuilder()..update(updates))._build();

  _$SyncPullResponse._(
      {required this.records, required this.nextCursor, required this.hasMore})
      : super._();
  @override
  SyncPullResponse rebuild(void Function(SyncPullResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncPullResponseBuilder toBuilder() =>
      SyncPullResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncPullResponse &&
        records == other.records &&
        nextCursor == other.nextCursor &&
        hasMore == other.hasMore;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, records.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jc(_$hash, hasMore.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncPullResponse')
          ..add('records', records)
          ..add('nextCursor', nextCursor)
          ..add('hasMore', hasMore))
        .toString();
  }
}

class SyncPullResponseBuilder
    implements Builder<SyncPullResponse, SyncPullResponseBuilder> {
  _$SyncPullResponse? _$v;

  ListBuilder<SyncPulledRecord>? _records;
  ListBuilder<SyncPulledRecord> get records =>
      _$this._records ??= ListBuilder<SyncPulledRecord>();
  set records(ListBuilder<SyncPulledRecord>? records) =>
      _$this._records = records;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  bool? _hasMore;
  bool? get hasMore => _$this._hasMore;
  set hasMore(bool? hasMore) => _$this._hasMore = hasMore;

  SyncPullResponseBuilder() {
    SyncPullResponse._defaults(this);
  }

  SyncPullResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _records = $v.records.toBuilder();
      _nextCursor = $v.nextCursor;
      _hasMore = $v.hasMore;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SyncPullResponse other) {
    _$v = other as _$SyncPullResponse;
  }

  @override
  void update(void Function(SyncPullResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncPullResponse build() => _build();

  _$SyncPullResponse _build() {
    _$SyncPullResponse _$result;
    try {
      _$result = _$v ??
          _$SyncPullResponse._(
            records: records.build(),
            nextCursor: BuiltValueNullFieldError.checkNotNull(
                nextCursor, r'SyncPullResponse', 'nextCursor'),
            hasMore: BuiltValueNullFieldError.checkNotNull(
                hasMore, r'SyncPullResponse', 'hasMore'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'records';
        records.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SyncPullResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
