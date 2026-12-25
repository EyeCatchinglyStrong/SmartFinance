// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'taxonomy.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$Taxonomy extends Taxonomy {
  @override
  final int taxonomyVersion;
  @override
  final BuiltList<TaxonomyIdMappingInner> idMapping;
  @override
  final BuiltList<TaxonomyCategory> categories;

  factory _$Taxonomy([void Function(TaxonomyBuilder)? updates]) =>
      (TaxonomyBuilder()..update(updates))._build();

  _$Taxonomy._(
      {required this.taxonomyVersion,
      required this.idMapping,
      required this.categories})
      : super._();
  @override
  Taxonomy rebuild(void Function(TaxonomyBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TaxonomyBuilder toBuilder() => TaxonomyBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Taxonomy &&
        taxonomyVersion == other.taxonomyVersion &&
        idMapping == other.idMapping &&
        categories == other.categories;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jc(_$hash, idMapping.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Taxonomy')
          ..add('taxonomyVersion', taxonomyVersion)
          ..add('idMapping', idMapping)
          ..add('categories', categories))
        .toString();
  }
}

class TaxonomyBuilder implements Builder<Taxonomy, TaxonomyBuilder> {
  _$Taxonomy? _$v;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  ListBuilder<TaxonomyIdMappingInner>? _idMapping;
  ListBuilder<TaxonomyIdMappingInner> get idMapping =>
      _$this._idMapping ??= ListBuilder<TaxonomyIdMappingInner>();
  set idMapping(ListBuilder<TaxonomyIdMappingInner>? idMapping) =>
      _$this._idMapping = idMapping;

  ListBuilder<TaxonomyCategory>? _categories;
  ListBuilder<TaxonomyCategory> get categories =>
      _$this._categories ??= ListBuilder<TaxonomyCategory>();
  set categories(ListBuilder<TaxonomyCategory>? categories) =>
      _$this._categories = categories;

  TaxonomyBuilder() {
    Taxonomy._defaults(this);
  }

  TaxonomyBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _taxonomyVersion = $v.taxonomyVersion;
      _idMapping = $v.idMapping.toBuilder();
      _categories = $v.categories.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Taxonomy other) {
    _$v = other as _$Taxonomy;
  }

  @override
  void update(void Function(TaxonomyBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Taxonomy build() => _build();

  _$Taxonomy _build() {
    _$Taxonomy _$result;
    try {
      _$result = _$v ??
          _$Taxonomy._(
            taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
                taxonomyVersion, r'Taxonomy', 'taxonomyVersion'),
            idMapping: idMapping.build(),
            categories: categories.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'idMapping';
        idMapping.build();
        _$failedField = 'categories';
        categories.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'Taxonomy', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
