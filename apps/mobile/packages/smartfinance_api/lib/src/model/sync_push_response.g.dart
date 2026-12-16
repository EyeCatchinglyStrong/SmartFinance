// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_push_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SyncPushResponse extends SyncPushResponse {
  @override
  final BuiltList<SyncPushResult> results;
  @override
  final String serverCursor;

  factory _$SyncPushResponse(
          [void Function(SyncPushResponseBuilder)? updates]) =>
      (SyncPushResponseBuilder()..update(updates))._build();

  _$SyncPushResponse._({required this.results, required this.serverCursor})
      : super._();
  @override
  SyncPushResponse rebuild(void Function(SyncPushResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SyncPushResponseBuilder toBuilder() =>
      SyncPushResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SyncPushResponse &&
        results == other.results &&
        serverCursor == other.serverCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, results.hashCode);
    _$hash = $jc(_$hash, serverCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SyncPushResponse')
          ..add('results', results)
          ..add('serverCursor', serverCursor))
        .toString();
  }
}

class SyncPushResponseBuilder
    implements Builder<SyncPushResponse, SyncPushResponseBuilder> {
  _$SyncPushResponse? _$v;

  ListBuilder<SyncPushResult>? _results;
  ListBuilder<SyncPushResult> get results =>
      _$this._results ??= ListBuilder<SyncPushResult>();
  set results(ListBuilder<SyncPushResult>? results) =>
      _$this._results = results;

  String? _serverCursor;
  String? get serverCursor => _$this._serverCursor;
  set serverCursor(String? serverCursor) => _$this._serverCursor = serverCursor;

  SyncPushResponseBuilder() {
    SyncPushResponse._defaults(this);
  }

  SyncPushResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _results = $v.results.toBuilder();
      _serverCursor = $v.serverCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SyncPushResponse other) {
    _$v = other as _$SyncPushResponse;
  }

  @override
  void update(void Function(SyncPushResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SyncPushResponse build() => _build();

  _$SyncPushResponse _build() {
    _$SyncPushResponse _$result;
    try {
      _$result = _$v ??
          _$SyncPushResponse._(
            results: results.build(),
            serverCursor: BuiltValueNullFieldError.checkNotNull(
                serverCursor, r'SyncPushResponse', 'serverCursor'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'results';
        results.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SyncPushResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
