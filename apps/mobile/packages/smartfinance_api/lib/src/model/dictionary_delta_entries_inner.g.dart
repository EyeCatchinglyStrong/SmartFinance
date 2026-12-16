// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dictionary_delta_entries_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DictionaryDeltaEntriesInner extends DictionaryDeltaEntriesInner {
  @override
  final String merchantKey;
  @override
  final String? displayNameFa;
  @override
  final String categoryId;
  @override
  final BuiltList<String>? aliases;
  @override
  final bool? removed;

  factory _$DictionaryDeltaEntriesInner(
          [void Function(DictionaryDeltaEntriesInnerBuilder)? updates]) =>
      (DictionaryDeltaEntriesInnerBuilder()..update(updates))._build();

  _$DictionaryDeltaEntriesInner._(
      {required this.merchantKey,
      this.displayNameFa,
      required this.categoryId,
      this.aliases,
      this.removed})
      : super._();
  @override
  DictionaryDeltaEntriesInner rebuild(
          void Function(DictionaryDeltaEntriesInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DictionaryDeltaEntriesInnerBuilder toBuilder() =>
      DictionaryDeltaEntriesInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DictionaryDeltaEntriesInner &&
        merchantKey == other.merchantKey &&
        displayNameFa == other.displayNameFa &&
        categoryId == other.categoryId &&
        aliases == other.aliases &&
        removed == other.removed;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, merchantKey.hashCode);
    _$hash = $jc(_$hash, displayNameFa.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, aliases.hashCode);
    _$hash = $jc(_$hash, removed.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DictionaryDeltaEntriesInner')
          ..add('merchantKey', merchantKey)
          ..add('displayNameFa', displayNameFa)
          ..add('categoryId', categoryId)
          ..add('aliases', aliases)
          ..add('removed', removed))
        .toString();
  }
}

class DictionaryDeltaEntriesInnerBuilder
    implements
        Builder<DictionaryDeltaEntriesInner,
            DictionaryDeltaEntriesInnerBuilder> {
  _$DictionaryDeltaEntriesInner? _$v;

  String? _merchantKey;
  String? get merchantKey => _$this._merchantKey;
  set merchantKey(String? merchantKey) => _$this._merchantKey = merchantKey;

  String? _displayNameFa;
  String? get displayNameFa => _$this._displayNameFa;
  set displayNameFa(String? displayNameFa) =>
      _$this._displayNameFa = displayNameFa;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  ListBuilder<String>? _aliases;
  ListBuilder<String> get aliases => _$this._aliases ??= ListBuilder<String>();
  set aliases(ListBuilder<String>? aliases) => _$this._aliases = aliases;

  bool? _removed;
  bool? get removed => _$this._removed;
  set removed(bool? removed) => _$this._removed = removed;

  DictionaryDeltaEntriesInnerBuilder() {
    DictionaryDeltaEntriesInner._defaults(this);
  }

  DictionaryDeltaEntriesInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _merchantKey = $v.merchantKey;
      _displayNameFa = $v.displayNameFa;
      _categoryId = $v.categoryId;
      _aliases = $v.aliases?.toBuilder();
      _removed = $v.removed;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DictionaryDeltaEntriesInner other) {
    _$v = other as _$DictionaryDeltaEntriesInner;
  }

  @override
  void update(void Function(DictionaryDeltaEntriesInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DictionaryDeltaEntriesInner build() => _build();

  _$DictionaryDeltaEntriesInner _build() {
    _$DictionaryDeltaEntriesInner _$result;
    try {
      _$result = _$v ??
          _$DictionaryDeltaEntriesInner._(
            merchantKey: BuiltValueNullFieldError.checkNotNull(
                merchantKey, r'DictionaryDeltaEntriesInner', 'merchantKey'),
            displayNameFa: displayNameFa,
            categoryId: BuiltValueNullFieldError.checkNotNull(
                categoryId, r'DictionaryDeltaEntriesInner', 'categoryId'),
            aliases: _aliases?.build(),
            removed: removed,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'aliases';
        _aliases?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'DictionaryDeltaEntriesInner', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
