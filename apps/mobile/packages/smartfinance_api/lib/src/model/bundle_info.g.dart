// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bundle_info.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$BundleInfo extends BundleInfo {
  @override
  final int version;
  @override
  final String sha256;
  @override
  final String keyId;
  @override
  final DateTime publishedAt;
  @override
  final String? publishedBy;
  @override
  final int templateCount;

  factory _$BundleInfo([void Function(BundleInfoBuilder)? updates]) =>
      (BundleInfoBuilder()..update(updates))._build();

  _$BundleInfo._(
      {required this.version,
      required this.sha256,
      required this.keyId,
      required this.publishedAt,
      this.publishedBy,
      required this.templateCount})
      : super._();
  @override
  BundleInfo rebuild(void Function(BundleInfoBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  BundleInfoBuilder toBuilder() => BundleInfoBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is BundleInfo &&
        version == other.version &&
        sha256 == other.sha256 &&
        keyId == other.keyId &&
        publishedAt == other.publishedAt &&
        publishedBy == other.publishedBy &&
        templateCount == other.templateCount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, sha256.hashCode);
    _$hash = $jc(_$hash, keyId.hashCode);
    _$hash = $jc(_$hash, publishedAt.hashCode);
    _$hash = $jc(_$hash, publishedBy.hashCode);
    _$hash = $jc(_$hash, templateCount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'BundleInfo')
          ..add('version', version)
          ..add('sha256', sha256)
          ..add('keyId', keyId)
          ..add('publishedAt', publishedAt)
          ..add('publishedBy', publishedBy)
          ..add('templateCount', templateCount))
        .toString();
  }
}

class BundleInfoBuilder implements Builder<BundleInfo, BundleInfoBuilder> {
  _$BundleInfo? _$v;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  String? _sha256;
  String? get sha256 => _$this._sha256;
  set sha256(String? sha256) => _$this._sha256 = sha256;

  String? _keyId;
  String? get keyId => _$this._keyId;
  set keyId(String? keyId) => _$this._keyId = keyId;

  DateTime? _publishedAt;
  DateTime? get publishedAt => _$this._publishedAt;
  set publishedAt(DateTime? publishedAt) => _$this._publishedAt = publishedAt;

  String? _publishedBy;
  String? get publishedBy => _$this._publishedBy;
  set publishedBy(String? publishedBy) => _$this._publishedBy = publishedBy;

  int? _templateCount;
  int? get templateCount => _$this._templateCount;
  set templateCount(int? templateCount) =>
      _$this._templateCount = templateCount;

  BundleInfoBuilder() {
    BundleInfo._defaults(this);
  }

  BundleInfoBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _version = $v.version;
      _sha256 = $v.sha256;
      _keyId = $v.keyId;
      _publishedAt = $v.publishedAt;
      _publishedBy = $v.publishedBy;
      _templateCount = $v.templateCount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(BundleInfo other) {
    _$v = other as _$BundleInfo;
  }

  @override
  void update(void Function(BundleInfoBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  BundleInfo build() => _build();

  _$BundleInfo _build() {
    final _$result = _$v ??
        _$BundleInfo._(
          version: BuiltValueNullFieldError.checkNotNull(
              version, r'BundleInfo', 'version'),
          sha256: BuiltValueNullFieldError.checkNotNull(
              sha256, r'BundleInfo', 'sha256'),
          keyId: BuiltValueNullFieldError.checkNotNull(
              keyId, r'BundleInfo', 'keyId'),
          publishedAt: BuiltValueNullFieldError.checkNotNull(
              publishedAt, r'BundleInfo', 'publishedAt'),
          publishedBy: publishedBy,
          templateCount: BuiltValueNullFieldError.checkNotNull(
              templateCount, r'BundleInfo', 'templateCount'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
