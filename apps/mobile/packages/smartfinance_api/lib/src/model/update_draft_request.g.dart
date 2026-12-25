// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_draft_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$UpdateDraftRequest extends UpdateDraftRequest {
  @override
  final String yaml;
  @override
  final int version;

  factory _$UpdateDraftRequest(
          [void Function(UpdateDraftRequestBuilder)? updates]) =>
      (UpdateDraftRequestBuilder()..update(updates))._build();

  _$UpdateDraftRequest._({required this.yaml, required this.version})
      : super._();
  @override
  UpdateDraftRequest rebuild(
          void Function(UpdateDraftRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  UpdateDraftRequestBuilder toBuilder() =>
      UpdateDraftRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UpdateDraftRequest &&
        yaml == other.yaml &&
        version == other.version;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, yaml.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'UpdateDraftRequest')
          ..add('yaml', yaml)
          ..add('version', version))
        .toString();
  }
}

class UpdateDraftRequestBuilder
    implements Builder<UpdateDraftRequest, UpdateDraftRequestBuilder> {
  _$UpdateDraftRequest? _$v;

  String? _yaml;
  String? get yaml => _$this._yaml;
  set yaml(String? yaml) => _$this._yaml = yaml;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  UpdateDraftRequestBuilder() {
    UpdateDraftRequest._defaults(this);
  }

  UpdateDraftRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _yaml = $v.yaml;
      _version = $v.version;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UpdateDraftRequest other) {
    _$v = other as _$UpdateDraftRequest;
  }

  @override
  void update(void Function(UpdateDraftRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UpdateDraftRequest build() => _build();

  _$UpdateDraftRequest _build() {
    final _$result = _$v ??
        _$UpdateDraftRequest._(
          yaml: BuiltValueNullFieldError.checkNotNull(
              yaml, r'UpdateDraftRequest', 'yaml'),
          version: BuiltValueNullFieldError.checkNotNull(
              version, r'UpdateDraftRequest', 'version'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
