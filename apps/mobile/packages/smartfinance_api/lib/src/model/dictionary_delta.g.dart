// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dictionary_delta.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DictionaryDelta extends DictionaryDelta {
  @override
  final int dictionaryVersion;
  @override
  final String? nextPageToken;
  @override
  final BuiltList<DictionaryDeltaEntriesInner> entries;

  factory _$DictionaryDelta([void Function(DictionaryDeltaBuilder)? updates]) =>
      (DictionaryDeltaBuilder()..update(updates))._build();

  _$DictionaryDelta._(
      {required this.dictionaryVersion,
      this.nextPageToken,
      required this.entries})
      : super._();
  @override
  DictionaryDelta rebuild(void Function(DictionaryDeltaBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DictionaryDeltaBuilder toBuilder() => DictionaryDeltaBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DictionaryDelta &&
        dictionaryVersion == other.dictionaryVersion &&
        nextPageToken == other.nextPageToken &&
        entries == other.entries;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, dictionaryVersion.hashCode);
    _$hash = $jc(_$hash, nextPageToken.hashCode);
    _$hash = $jc(_$hash, entries.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DictionaryDelta')
          ..add('dictionaryVersion', dictionaryVersion)
          ..add('nextPageToken', nextPageToken)
          ..add('entries', entries))
        .toString();
  }
}

class DictionaryDeltaBuilder
    implements Builder<DictionaryDelta, DictionaryDeltaBuilder> {
  _$DictionaryDelta? _$v;

  int? _dictionaryVersion;
  int? get dictionaryVersion => _$this._dictionaryVersion;
  set dictionaryVersion(int? dictionaryVersion) =>
      _$this._dictionaryVersion = dictionaryVersion;

  String? _nextPageToken;
  String? get nextPageToken => _$this._nextPageToken;
  set nextPageToken(String? nextPageToken) =>
      _$this._nextPageToken = nextPageToken;

  ListBuilder<DictionaryDeltaEntriesInner>? _entries;
  ListBuilder<DictionaryDeltaEntriesInner> get entries =>
      _$this._entries ??= ListBuilder<DictionaryDeltaEntriesInner>();
  set entries(ListBuilder<DictionaryDeltaEntriesInner>? entries) =>
      _$this._entries = entries;

  DictionaryDeltaBuilder() {
    DictionaryDelta._defaults(this);
  }

  DictionaryDeltaBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _dictionaryVersion = $v.dictionaryVersion;
      _nextPageToken = $v.nextPageToken;
      _entries = $v.entries.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DictionaryDelta other) {
    _$v = other as _$DictionaryDelta;
  }

  @override
  void update(void Function(DictionaryDeltaBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DictionaryDelta build() => _build();

  _$DictionaryDelta _build() {
    _$DictionaryDelta _$result;
    try {
      _$result = _$v ??
          _$DictionaryDelta._(
            dictionaryVersion: BuiltValueNullFieldError.checkNotNull(
                dictionaryVersion, r'DictionaryDelta', 'dictionaryVersion'),
            nextPageToken: nextPageToken,
            entries: entries.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'entries';
        entries.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'DictionaryDelta', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
