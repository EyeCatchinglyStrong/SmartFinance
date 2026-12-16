// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_proposal_samples200_response_samples_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminProposalSamples200ResponseSamplesInner
    extends AdminProposalSamples200ResponseSamplesInner {
  @override
  final String skeletonText;
  @override
  final int deviceCount;

  factory _$AdminProposalSamples200ResponseSamplesInner(
          [void Function(AdminProposalSamples200ResponseSamplesInnerBuilder)?
              updates]) =>
      (AdminProposalSamples200ResponseSamplesInnerBuilder()..update(updates))
          ._build();

  _$AdminProposalSamples200ResponseSamplesInner._(
      {required this.skeletonText, required this.deviceCount})
      : super._();
  @override
  AdminProposalSamples200ResponseSamplesInner rebuild(
          void Function(AdminProposalSamples200ResponseSamplesInnerBuilder)
              updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminProposalSamples200ResponseSamplesInnerBuilder toBuilder() =>
      AdminProposalSamples200ResponseSamplesInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminProposalSamples200ResponseSamplesInner &&
        skeletonText == other.skeletonText &&
        deviceCount == other.deviceCount;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, skeletonText.hashCode);
    _$hash = $jc(_$hash, deviceCount.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'AdminProposalSamples200ResponseSamplesInner')
          ..add('skeletonText', skeletonText)
          ..add('deviceCount', deviceCount))
        .toString();
  }
}

class AdminProposalSamples200ResponseSamplesInnerBuilder
    implements
        Builder<AdminProposalSamples200ResponseSamplesInner,
            AdminProposalSamples200ResponseSamplesInnerBuilder> {
  _$AdminProposalSamples200ResponseSamplesInner? _$v;

  String? _skeletonText;
  String? get skeletonText => _$this._skeletonText;
  set skeletonText(String? skeletonText) => _$this._skeletonText = skeletonText;

  int? _deviceCount;
  int? get deviceCount => _$this._deviceCount;
  set deviceCount(int? deviceCount) => _$this._deviceCount = deviceCount;

  AdminProposalSamples200ResponseSamplesInnerBuilder() {
    AdminProposalSamples200ResponseSamplesInner._defaults(this);
  }

  AdminProposalSamples200ResponseSamplesInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _skeletonText = $v.skeletonText;
      _deviceCount = $v.deviceCount;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminProposalSamples200ResponseSamplesInner other) {
    _$v = other as _$AdminProposalSamples200ResponseSamplesInner;
  }

  @override
  void update(
      void Function(AdminProposalSamples200ResponseSamplesInnerBuilder)?
          updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminProposalSamples200ResponseSamplesInner build() => _build();

  _$AdminProposalSamples200ResponseSamplesInner _build() {
    final _$result = _$v ??
        _$AdminProposalSamples200ResponseSamplesInner._(
          skeletonText: BuiltValueNullFieldError.checkNotNull(skeletonText,
              r'AdminProposalSamples200ResponseSamplesInner', 'skeletonText'),
          deviceCount: BuiltValueNullFieldError.checkNotNull(deviceCount,
              r'AdminProposalSamples200ResponseSamplesInner', 'deviceCount'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
