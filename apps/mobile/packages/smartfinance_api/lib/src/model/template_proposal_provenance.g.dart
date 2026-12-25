// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_proposal_provenance.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$TemplateProposalProvenance extends TemplateProposalProvenance {
  @override
  final String modelId;
  @override
  final String promptVersion;
  @override
  final int calibratedConfidenceBp;

  factory _$TemplateProposalProvenance(
          [void Function(TemplateProposalProvenanceBuilder)? updates]) =>
      (TemplateProposalProvenanceBuilder()..update(updates))._build();

  _$TemplateProposalProvenance._(
      {required this.modelId,
      required this.promptVersion,
      required this.calibratedConfidenceBp})
      : super._();
  @override
  TemplateProposalProvenance rebuild(
          void Function(TemplateProposalProvenanceBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TemplateProposalProvenanceBuilder toBuilder() =>
      TemplateProposalProvenanceBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TemplateProposalProvenance &&
        modelId == other.modelId &&
        promptVersion == other.promptVersion &&
        calibratedConfidenceBp == other.calibratedConfidenceBp;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, modelId.hashCode);
    _$hash = $jc(_$hash, promptVersion.hashCode);
    _$hash = $jc(_$hash, calibratedConfidenceBp.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TemplateProposalProvenance')
          ..add('modelId', modelId)
          ..add('promptVersion', promptVersion)
          ..add('calibratedConfidenceBp', calibratedConfidenceBp))
        .toString();
  }
}

class TemplateProposalProvenanceBuilder
    implements
        Builder<TemplateProposalProvenance, TemplateProposalProvenanceBuilder> {
  _$TemplateProposalProvenance? _$v;

  String? _modelId;
  String? get modelId => _$this._modelId;
  set modelId(String? modelId) => _$this._modelId = modelId;

  String? _promptVersion;
  String? get promptVersion => _$this._promptVersion;
  set promptVersion(String? promptVersion) =>
      _$this._promptVersion = promptVersion;

  int? _calibratedConfidenceBp;
  int? get calibratedConfidenceBp => _$this._calibratedConfidenceBp;
  set calibratedConfidenceBp(int? calibratedConfidenceBp) =>
      _$this._calibratedConfidenceBp = calibratedConfidenceBp;

  TemplateProposalProvenanceBuilder() {
    TemplateProposalProvenance._defaults(this);
  }

  TemplateProposalProvenanceBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _modelId = $v.modelId;
      _promptVersion = $v.promptVersion;
      _calibratedConfidenceBp = $v.calibratedConfidenceBp;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TemplateProposalProvenance other) {
    _$v = other as _$TemplateProposalProvenance;
  }

  @override
  void update(void Function(TemplateProposalProvenanceBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TemplateProposalProvenance build() => _build();

  _$TemplateProposalProvenance _build() {
    final _$result = _$v ??
        _$TemplateProposalProvenance._(
          modelId: BuiltValueNullFieldError.checkNotNull(
              modelId, r'TemplateProposalProvenance', 'modelId'),
          promptVersion: BuiltValueNullFieldError.checkNotNull(
              promptVersion, r'TemplateProposalProvenance', 'promptVersion'),
          calibratedConfidenceBp: BuiltValueNullFieldError.checkNotNull(
              calibratedConfidenceBp,
              r'TemplateProposalProvenance',
              'calibratedConfidenceBp'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
