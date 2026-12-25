// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_proposal_samples200_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminProposalSamples200Response
    extends AdminProposalSamples200Response {
  @override
  final BuiltList<AdminProposalSamples200ResponseSamplesInner> samples;

  factory _$AdminProposalSamples200Response(
          [void Function(AdminProposalSamples200ResponseBuilder)? updates]) =>
      (AdminProposalSamples200ResponseBuilder()..update(updates))._build();

  _$AdminProposalSamples200Response._({required this.samples}) : super._();
  @override
  AdminProposalSamples200Response rebuild(
          void Function(AdminProposalSamples200ResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminProposalSamples200ResponseBuilder toBuilder() =>
      AdminProposalSamples200ResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminProposalSamples200Response && samples == other.samples;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, samples.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminProposalSamples200Response')
          ..add('samples', samples))
        .toString();
  }
}

class AdminProposalSamples200ResponseBuilder
    implements
        Builder<AdminProposalSamples200Response,
            AdminProposalSamples200ResponseBuilder> {
  _$AdminProposalSamples200Response? _$v;

  ListBuilder<AdminProposalSamples200ResponseSamplesInner>? _samples;
  ListBuilder<AdminProposalSamples200ResponseSamplesInner> get samples =>
      _$this._samples ??=
          ListBuilder<AdminProposalSamples200ResponseSamplesInner>();
  set samples(
          ListBuilder<AdminProposalSamples200ResponseSamplesInner>? samples) =>
      _$this._samples = samples;

  AdminProposalSamples200ResponseBuilder() {
    AdminProposalSamples200Response._defaults(this);
  }

  AdminProposalSamples200ResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _samples = $v.samples.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminProposalSamples200Response other) {
    _$v = other as _$AdminProposalSamples200Response;
  }

  @override
  void update(void Function(AdminProposalSamples200ResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminProposalSamples200Response build() => _build();

  _$AdminProposalSamples200Response _build() {
    _$AdminProposalSamples200Response _$result;
    try {
      _$result = _$v ??
          _$AdminProposalSamples200Response._(
            samples: samples.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'samples';
        samples.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AdminProposalSamples200Response', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
