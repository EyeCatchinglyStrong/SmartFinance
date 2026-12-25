// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_template_list.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminTemplateList extends AdminTemplateList {
  @override
  final int bundleVersion;
  @override
  final String bundleSha256;
  @override
  final String keyId;
  @override
  final BuiltList<AdminTemplate> templates;

  factory _$AdminTemplateList(
          [void Function(AdminTemplateListBuilder)? updates]) =>
      (AdminTemplateListBuilder()..update(updates))._build();

  _$AdminTemplateList._(
      {required this.bundleVersion,
      required this.bundleSha256,
      required this.keyId,
      required this.templates})
      : super._();
  @override
  AdminTemplateList rebuild(void Function(AdminTemplateListBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminTemplateListBuilder toBuilder() =>
      AdminTemplateListBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminTemplateList &&
        bundleVersion == other.bundleVersion &&
        bundleSha256 == other.bundleSha256 &&
        keyId == other.keyId &&
        templates == other.templates;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, bundleVersion.hashCode);
    _$hash = $jc(_$hash, bundleSha256.hashCode);
    _$hash = $jc(_$hash, keyId.hashCode);
    _$hash = $jc(_$hash, templates.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminTemplateList')
          ..add('bundleVersion', bundleVersion)
          ..add('bundleSha256', bundleSha256)
          ..add('keyId', keyId)
          ..add('templates', templates))
        .toString();
  }
}

class AdminTemplateListBuilder
    implements Builder<AdminTemplateList, AdminTemplateListBuilder> {
  _$AdminTemplateList? _$v;

  int? _bundleVersion;
  int? get bundleVersion => _$this._bundleVersion;
  set bundleVersion(int? bundleVersion) =>
      _$this._bundleVersion = bundleVersion;

  String? _bundleSha256;
  String? get bundleSha256 => _$this._bundleSha256;
  set bundleSha256(String? bundleSha256) => _$this._bundleSha256 = bundleSha256;

  String? _keyId;
  String? get keyId => _$this._keyId;
  set keyId(String? keyId) => _$this._keyId = keyId;

  ListBuilder<AdminTemplate>? _templates;
  ListBuilder<AdminTemplate> get templates =>
      _$this._templates ??= ListBuilder<AdminTemplate>();
  set templates(ListBuilder<AdminTemplate>? templates) =>
      _$this._templates = templates;

  AdminTemplateListBuilder() {
    AdminTemplateList._defaults(this);
  }

  AdminTemplateListBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _bundleVersion = $v.bundleVersion;
      _bundleSha256 = $v.bundleSha256;
      _keyId = $v.keyId;
      _templates = $v.templates.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminTemplateList other) {
    _$v = other as _$AdminTemplateList;
  }

  @override
  void update(void Function(AdminTemplateListBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminTemplateList build() => _build();

  _$AdminTemplateList _build() {
    _$AdminTemplateList _$result;
    try {
      _$result = _$v ??
          _$AdminTemplateList._(
            bundleVersion: BuiltValueNullFieldError.checkNotNull(
                bundleVersion, r'AdminTemplateList', 'bundleVersion'),
            bundleSha256: BuiltValueNullFieldError.checkNotNull(
                bundleSha256, r'AdminTemplateList', 'bundleSha256'),
            keyId: BuiltValueNullFieldError.checkNotNull(
                keyId, r'AdminTemplateList', 'keyId'),
            templates: templates.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'templates';
        templates.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AdminTemplateList', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
