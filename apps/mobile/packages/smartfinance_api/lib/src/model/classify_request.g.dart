// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classify_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ClassifyRequest extends ClassifyRequest {
  @override
  final int taxonomyVersion;
  @override
  final BuiltList<ClassifyItem> items;

  factory _$ClassifyRequest([void Function(ClassifyRequestBuilder)? updates]) =>
      (ClassifyRequestBuilder()..update(updates))._build();

  _$ClassifyRequest._({required this.taxonomyVersion, required this.items})
      : super._();
  @override
  ClassifyRequest rebuild(void Function(ClassifyRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ClassifyRequestBuilder toBuilder() => ClassifyRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ClassifyRequest &&
        taxonomyVersion == other.taxonomyVersion &&
        items == other.items;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jc(_$hash, items.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ClassifyRequest')
          ..add('taxonomyVersion', taxonomyVersion)
          ..add('items', items))
        .toString();
  }
}

class ClassifyRequestBuilder
    implements Builder<ClassifyRequest, ClassifyRequestBuilder> {
  _$ClassifyRequest? _$v;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  ListBuilder<ClassifyItem>? _items;
  ListBuilder<ClassifyItem> get items =>
      _$this._items ??= ListBuilder<ClassifyItem>();
  set items(ListBuilder<ClassifyItem>? items) => _$this._items = items;

  ClassifyRequestBuilder() {
    ClassifyRequest._defaults(this);
  }

  ClassifyRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _taxonomyVersion = $v.taxonomyVersion;
      _items = $v.items.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ClassifyRequest other) {
    _$v = other as _$ClassifyRequest;
  }

  @override
  void update(void Function(ClassifyRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ClassifyRequest build() => _build();

  _$ClassifyRequest _build() {
    _$ClassifyRequest _$result;
    try {
      _$result = _$v ??
          _$ClassifyRequest._(
            taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
                taxonomyVersion, r'ClassifyRequest', 'taxonomyVersion'),
            items: items.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'items';
        items.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ClassifyRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
