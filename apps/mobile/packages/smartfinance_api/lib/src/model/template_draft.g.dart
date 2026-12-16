// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_draft.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$TemplateDraft extends TemplateDraft {
  @override
  final String id;
  @override
  final String bankId;
  @override
  final String? baseTemplateId;
  @override
  final String? proposalId;
  @override
  final String yaml;
  @override
  final int version;
  @override
  final DraftTestResult? lastTest;
  @override
  final DateTime updatedAt;

  factory _$TemplateDraft([void Function(TemplateDraftBuilder)? updates]) =>
      (TemplateDraftBuilder()..update(updates))._build();

  _$TemplateDraft._(
      {required this.id,
      required this.bankId,
      this.baseTemplateId,
      this.proposalId,
      required this.yaml,
      required this.version,
      this.lastTest,
      required this.updatedAt})
      : super._();
  @override
  TemplateDraft rebuild(void Function(TemplateDraftBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TemplateDraftBuilder toBuilder() => TemplateDraftBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TemplateDraft &&
        id == other.id &&
        bankId == other.bankId &&
        baseTemplateId == other.baseTemplateId &&
        proposalId == other.proposalId &&
        yaml == other.yaml &&
        version == other.version &&
        lastTest == other.lastTest &&
        updatedAt == other.updatedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jc(_$hash, baseTemplateId.hashCode);
    _$hash = $jc(_$hash, proposalId.hashCode);
    _$hash = $jc(_$hash, yaml.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, lastTest.hashCode);
    _$hash = $jc(_$hash, updatedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TemplateDraft')
          ..add('id', id)
          ..add('bankId', bankId)
          ..add('baseTemplateId', baseTemplateId)
          ..add('proposalId', proposalId)
          ..add('yaml', yaml)
          ..add('version', version)
          ..add('lastTest', lastTest)
          ..add('updatedAt', updatedAt))
        .toString();
  }
}

class TemplateDraftBuilder
    implements Builder<TemplateDraft, TemplateDraftBuilder> {
  _$TemplateDraft? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  String? _baseTemplateId;
  String? get baseTemplateId => _$this._baseTemplateId;
  set baseTemplateId(String? baseTemplateId) =>
      _$this._baseTemplateId = baseTemplateId;

  String? _proposalId;
  String? get proposalId => _$this._proposalId;
  set proposalId(String? proposalId) => _$this._proposalId = proposalId;

  String? _yaml;
  String? get yaml => _$this._yaml;
  set yaml(String? yaml) => _$this._yaml = yaml;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  DraftTestResultBuilder? _lastTest;
  DraftTestResultBuilder get lastTest =>
      _$this._lastTest ??= DraftTestResultBuilder();
  set lastTest(DraftTestResultBuilder? lastTest) => _$this._lastTest = lastTest;

  DateTime? _updatedAt;
  DateTime? get updatedAt => _$this._updatedAt;
  set updatedAt(DateTime? updatedAt) => _$this._updatedAt = updatedAt;

  TemplateDraftBuilder() {
    TemplateDraft._defaults(this);
  }

  TemplateDraftBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _bankId = $v.bankId;
      _baseTemplateId = $v.baseTemplateId;
      _proposalId = $v.proposalId;
      _yaml = $v.yaml;
      _version = $v.version;
      _lastTest = $v.lastTest?.toBuilder();
      _updatedAt = $v.updatedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TemplateDraft other) {
    _$v = other as _$TemplateDraft;
  }

  @override
  void update(void Function(TemplateDraftBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TemplateDraft build() => _build();

  _$TemplateDraft _build() {
    _$TemplateDraft _$result;
    try {
      _$result = _$v ??
          _$TemplateDraft._(
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'TemplateDraft', 'id'),
            bankId: BuiltValueNullFieldError.checkNotNull(
                bankId, r'TemplateDraft', 'bankId'),
            baseTemplateId: baseTemplateId,
            proposalId: proposalId,
            yaml: BuiltValueNullFieldError.checkNotNull(
                yaml, r'TemplateDraft', 'yaml'),
            version: BuiltValueNullFieldError.checkNotNull(
                version, r'TemplateDraft', 'version'),
            lastTest: _lastTest?.build(),
            updatedAt: BuiltValueNullFieldError.checkNotNull(
                updatedAt, r'TemplateDraft', 'updatedAt'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'lastTest';
        _lastTest?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'TemplateDraft', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
