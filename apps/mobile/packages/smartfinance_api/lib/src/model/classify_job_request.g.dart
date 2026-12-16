// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classify_job_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ClassifyJobRequest extends ClassifyJobRequest {
  @override
  final int taxonomyVersion;
  @override
  final BuiltList<ClassifyItem> items;

  factory _$ClassifyJobRequest(
          [void Function(ClassifyJobRequestBuilder)? updates]) =>
      (ClassifyJobRequestBuilder()..update(updates))._build();

  _$ClassifyJobRequest._({required this.taxonomyVersion, required this.items})
      : super._();
  @override
  ClassifyJobRequest rebuild(
          void Function(ClassifyJobRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ClassifyJobRequestBuilder toBuilder() =>
      ClassifyJobRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ClassifyJobRequest &&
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
    return (newBuiltValueToStringHelper(r'ClassifyJobRequest')
          ..add('taxonomyVersion', taxonomyVersion)
          ..add('items', items))
        .toString();
  }
}

class ClassifyJobRequestBuilder
    implements Builder<ClassifyJobRequest, ClassifyJobRequestBuilder> {
  _$ClassifyJobRequest? _$v;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  ListBuilder<ClassifyItem>? _items;
  ListBuilder<ClassifyItem> get items =>
      _$this._items ??= ListBuilder<ClassifyItem>();
  set items(ListBuilder<ClassifyItem>? items) => _$this._items = items;

  ClassifyJobRequestBuilder() {
    ClassifyJobRequest._defaults(this);
  }

  ClassifyJobRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _taxonomyVersion = $v.taxonomyVersion;
      _items = $v.items.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ClassifyJobRequest other) {
    _$v = other as _$ClassifyJobRequest;
  }

  @override
  void update(void Function(ClassifyJobRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ClassifyJobRequest build() => _build();

  _$ClassifyJobRequest _build() {
    _$ClassifyJobRequest _$result;
    try {
      _$result = _$v ??
          _$ClassifyJobRequest._(
            taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
                taxonomyVersion, r'ClassifyJobRequest', 'taxonomyVersion'),
            items: items.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'items';
        items.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ClassifyJobRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
