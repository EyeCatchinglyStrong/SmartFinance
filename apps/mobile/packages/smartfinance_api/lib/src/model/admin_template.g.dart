// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_template.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminTemplate extends AdminTemplate {
  @override
  final String templateId;
  @override
  final String bankId;
  @override
  final String version;
  @override
  final int? matchRateBp;
  @override
  final int fixturesPassing;
  @override
  final int openProposals;
  @override
  final bool needsReview;

  factory _$AdminTemplate([void Function(AdminTemplateBuilder)? updates]) =>
      (AdminTemplateBuilder()..update(updates))._build();

  _$AdminTemplate._(
      {required this.templateId,
      required this.bankId,
      required this.version,
      this.matchRateBp,
      required this.fixturesPassing,
      required this.openProposals,
      required this.needsReview})
      : super._();
  @override
  AdminTemplate rebuild(void Function(AdminTemplateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminTemplateBuilder toBuilder() => AdminTemplateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminTemplate &&
        templateId == other.templateId &&
        bankId == other.bankId &&
        version == other.version &&
        matchRateBp == other.matchRateBp &&
        fixturesPassing == other.fixturesPassing &&
        openProposals == other.openProposals &&
        needsReview == other.needsReview;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, templateId.hashCode);
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, matchRateBp.hashCode);
    _$hash = $jc(_$hash, fixturesPassing.hashCode);
    _$hash = $jc(_$hash, openProposals.hashCode);
    _$hash = $jc(_$hash, needsReview.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminTemplate')
          ..add('templateId', templateId)
          ..add('bankId', bankId)
          ..add('version', version)
          ..add('matchRateBp', matchRateBp)
          ..add('fixturesPassing', fixturesPassing)
          ..add('openProposals', openProposals)
          ..add('needsReview', needsReview))
        .toString();
  }
}

class AdminTemplateBuilder
    implements Builder<AdminTemplate, AdminTemplateBuilder> {
  _$AdminTemplate? _$v;

  String? _templateId;
  String? get templateId => _$this._templateId;
  set templateId(String? templateId) => _$this._templateId = templateId;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  String? _version;
  String? get version => _$this._version;
  set version(String? version) => _$this._version = version;

  int? _matchRateBp;
  int? get matchRateBp => _$this._matchRateBp;
  set matchRateBp(int? matchRateBp) => _$this._matchRateBp = matchRateBp;

  int? _fixturesPassing;
  int? get fixturesPassing => _$this._fixturesPassing;
  set fixturesPassing(int? fixturesPassing) =>
      _$this._fixturesPassing = fixturesPassing;

  int? _openProposals;
  int? get openProposals => _$this._openProposals;
  set openProposals(int? openProposals) =>
      _$this._openProposals = openProposals;

  bool? _needsReview;
  bool? get needsReview => _$this._needsReview;
  set needsReview(bool? needsReview) => _$this._needsReview = needsReview;

  AdminTemplateBuilder() {
    AdminTemplate._defaults(this);
  }

  AdminTemplateBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _templateId = $v.templateId;
      _bankId = $v.bankId;
      _version = $v.version;
      _matchRateBp = $v.matchRateBp;
      _fixturesPassing = $v.fixturesPassing;
      _openProposals = $v.openProposals;
      _needsReview = $v.needsReview;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminTemplate other) {
    _$v = other as _$AdminTemplate;
  }

  @override
  void update(void Function(AdminTemplateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminTemplate build() => _build();

  _$AdminTemplate _build() {
    final _$result = _$v ??
        _$AdminTemplate._(
          templateId: BuiltValueNullFieldError.checkNotNull(
              templateId, r'AdminTemplate', 'templateId'),
          bankId: BuiltValueNullFieldError.checkNotNull(
              bankId, r'AdminTemplate', 'bankId'),
          version: BuiltValueNullFieldError.checkNotNull(
              version, r'AdminTemplate', 'version'),
          matchRateBp: matchRateBp,
          fixturesPassing: BuiltValueNullFieldError.checkNotNull(
              fixturesPassing, r'AdminTemplate', 'fixturesPassing'),
          openProposals: BuiltValueNullFieldError.checkNotNull(
              openProposals, r'AdminTemplate', 'openProposals'),
          needsReview: BuiltValueNullFieldError.checkNotNull(
              needsReview, r'AdminTemplate', 'needsReview'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
