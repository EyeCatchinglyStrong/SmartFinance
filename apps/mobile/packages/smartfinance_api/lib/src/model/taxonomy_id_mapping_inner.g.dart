// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'taxonomy_id_mapping_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$TaxonomyIdMappingInner extends TaxonomyIdMappingInner {
  @override
  final String oldId;
  @override
  final String newId;

  factory _$TaxonomyIdMappingInner(
          [void Function(TaxonomyIdMappingInnerBuilder)? updates]) =>
      (TaxonomyIdMappingInnerBuilder()..update(updates))._build();

  _$TaxonomyIdMappingInner._({required this.oldId, required this.newId})
      : super._();
  @override
  TaxonomyIdMappingInner rebuild(
          void Function(TaxonomyIdMappingInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TaxonomyIdMappingInnerBuilder toBuilder() =>
      TaxonomyIdMappingInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TaxonomyIdMappingInner &&
        oldId == other.oldId &&
        newId == other.newId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, oldId.hashCode);
    _$hash = $jc(_$hash, newId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TaxonomyIdMappingInner')
          ..add('oldId', oldId)
          ..add('newId', newId))
        .toString();
  }
}

class TaxonomyIdMappingInnerBuilder
    implements Builder<TaxonomyIdMappingInner, TaxonomyIdMappingInnerBuilder> {
  _$TaxonomyIdMappingInner? _$v;

  String? _oldId;
  String? get oldId => _$this._oldId;
  set oldId(String? oldId) => _$this._oldId = oldId;

  String? _newId;
  String? get newId => _$this._newId;
  set newId(String? newId) => _$this._newId = newId;

  TaxonomyIdMappingInnerBuilder() {
    TaxonomyIdMappingInner._defaults(this);
  }

  TaxonomyIdMappingInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _oldId = $v.oldId;
      _newId = $v.newId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TaxonomyIdMappingInner other) {
    _$v = other as _$TaxonomyIdMappingInner;
  }

  @override
  void update(void Function(TaxonomyIdMappingInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TaxonomyIdMappingInner build() => _build();

  _$TaxonomyIdMappingInner _build() {
    final _$result = _$v ??
        _$TaxonomyIdMappingInner._(
          oldId: BuiltValueNullFieldError.checkNotNull(
              oldId, r'TaxonomyIdMappingInner', 'oldId'),
          newId: BuiltValueNullFieldError.checkNotNull(
              newId, r'TaxonomyIdMappingInner', 'newId'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
