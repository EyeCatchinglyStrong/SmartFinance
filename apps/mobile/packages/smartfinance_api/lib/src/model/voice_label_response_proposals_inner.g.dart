// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_label_response_proposals_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$VoiceLabelResponseProposalsInner
    extends VoiceLabelResponseProposalsInner {
  @override
  final String rowId;
  @override
  final String? merchantKey;
  @override
  final String? merchantDisplayFa;
  @override
  final String? categoryId;
  @override
  final num? confidence;
  @override
  final bool? replacesUserLabel;
  @override
  final String? reasonFa;

  factory _$VoiceLabelResponseProposalsInner(
          [void Function(VoiceLabelResponseProposalsInnerBuilder)? updates]) =>
      (VoiceLabelResponseProposalsInnerBuilder()..update(updates))._build();

  _$VoiceLabelResponseProposalsInner._(
      {required this.rowId,
      this.merchantKey,
      this.merchantDisplayFa,
      this.categoryId,
      this.confidence,
      this.replacesUserLabel,
      this.reasonFa})
      : super._();
  @override
  VoiceLabelResponseProposalsInner rebuild(
          void Function(VoiceLabelResponseProposalsInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VoiceLabelResponseProposalsInnerBuilder toBuilder() =>
      VoiceLabelResponseProposalsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VoiceLabelResponseProposalsInner &&
        rowId == other.rowId &&
        merchantKey == other.merchantKey &&
        merchantDisplayFa == other.merchantDisplayFa &&
        categoryId == other.categoryId &&
        confidence == other.confidence &&
        replacesUserLabel == other.replacesUserLabel &&
        reasonFa == other.reasonFa;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, rowId.hashCode);
    _$hash = $jc(_$hash, merchantKey.hashCode);
    _$hash = $jc(_$hash, merchantDisplayFa.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, confidence.hashCode);
    _$hash = $jc(_$hash, replacesUserLabel.hashCode);
    _$hash = $jc(_$hash, reasonFa.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VoiceLabelResponseProposalsInner')
          ..add('rowId', rowId)
          ..add('merchantKey', merchantKey)
          ..add('merchantDisplayFa', merchantDisplayFa)
          ..add('categoryId', categoryId)
          ..add('confidence', confidence)
          ..add('replacesUserLabel', replacesUserLabel)
          ..add('reasonFa', reasonFa))
        .toString();
  }
}

class VoiceLabelResponseProposalsInnerBuilder
    implements
        Builder<VoiceLabelResponseProposalsInner,
            VoiceLabelResponseProposalsInnerBuilder> {
  _$VoiceLabelResponseProposalsInner? _$v;

  String? _rowId;
  String? get rowId => _$this._rowId;
  set rowId(String? rowId) => _$this._rowId = rowId;

  String? _merchantKey;
  String? get merchantKey => _$this._merchantKey;
  set merchantKey(String? merchantKey) => _$this._merchantKey = merchantKey;

  String? _merchantDisplayFa;
  String? get merchantDisplayFa => _$this._merchantDisplayFa;
  set merchantDisplayFa(String? merchantDisplayFa) =>
      _$this._merchantDisplayFa = merchantDisplayFa;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  num? _confidence;
  num? get confidence => _$this._confidence;
  set confidence(num? confidence) => _$this._confidence = confidence;

  bool? _replacesUserLabel;
  bool? get replacesUserLabel => _$this._replacesUserLabel;
  set replacesUserLabel(bool? replacesUserLabel) =>
      _$this._replacesUserLabel = replacesUserLabel;

  String? _reasonFa;
  String? get reasonFa => _$this._reasonFa;
  set reasonFa(String? reasonFa) => _$this._reasonFa = reasonFa;

  VoiceLabelResponseProposalsInnerBuilder() {
    VoiceLabelResponseProposalsInner._defaults(this);
  }

  VoiceLabelResponseProposalsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _rowId = $v.rowId;
      _merchantKey = $v.merchantKey;
      _merchantDisplayFa = $v.merchantDisplayFa;
      _categoryId = $v.categoryId;
      _confidence = $v.confidence;
      _replacesUserLabel = $v.replacesUserLabel;
      _reasonFa = $v.reasonFa;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VoiceLabelResponseProposalsInner other) {
    _$v = other as _$VoiceLabelResponseProposalsInner;
  }

  @override
  void update(void Function(VoiceLabelResponseProposalsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VoiceLabelResponseProposalsInner build() => _build();

  _$VoiceLabelResponseProposalsInner _build() {
    final _$result = _$v ??
        _$VoiceLabelResponseProposalsInner._(
          rowId: BuiltValueNullFieldError.checkNotNull(
              rowId, r'VoiceLabelResponseProposalsInner', 'rowId'),
          merchantKey: merchantKey,
          merchantDisplayFa: merchantDisplayFa,
          categoryId: categoryId,
          confidence: confidence,
          replacesUserLabel: replacesUserLabel,
          reasonFa: reasonFa,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
