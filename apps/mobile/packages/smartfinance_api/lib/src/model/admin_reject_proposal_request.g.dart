// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reject_proposal_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminRejectProposalRequest extends AdminRejectProposalRequest {
  @override
  final String reason;

  factory _$AdminRejectProposalRequest(
          [void Function(AdminRejectProposalRequestBuilder)? updates]) =>
      (AdminRejectProposalRequestBuilder()..update(updates))._build();

  _$AdminRejectProposalRequest._({required this.reason}) : super._();
  @override
  AdminRejectProposalRequest rebuild(
          void Function(AdminRejectProposalRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminRejectProposalRequestBuilder toBuilder() =>
      AdminRejectProposalRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminRejectProposalRequest && reason == other.reason;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, reason.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminRejectProposalRequest')
          ..add('reason', reason))
        .toString();
  }
}

class AdminRejectProposalRequestBuilder
    implements
        Builder<AdminRejectProposalRequest, AdminRejectProposalRequestBuilder> {
  _$AdminRejectProposalRequest? _$v;

  String? _reason;
  String? get reason => _$this._reason;
  set reason(String? reason) => _$this._reason = reason;

  AdminRejectProposalRequestBuilder() {
    AdminRejectProposalRequest._defaults(this);
  }

  AdminRejectProposalRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _reason = $v.reason;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminRejectProposalRequest other) {
    _$v = other as _$AdminRejectProposalRequest;
  }

  @override
  void update(void Function(AdminRejectProposalRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminRejectProposalRequest build() => _build();

  _$AdminRejectProposalRequest _build() {
    final _$result = _$v ??
        _$AdminRejectProposalRequest._(
          reason: BuiltValueNullFieldError.checkNotNull(
              reason, r'AdminRejectProposalRequest', 'reason'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
