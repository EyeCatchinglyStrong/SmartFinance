// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_list_proposals200_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminListProposals200Response extends AdminListProposals200Response {
  @override
  final BuiltList<TemplateProposal> proposals;

  factory _$AdminListProposals200Response(
          [void Function(AdminListProposals200ResponseBuilder)? updates]) =>
      (AdminListProposals200ResponseBuilder()..update(updates))._build();

  _$AdminListProposals200Response._({required this.proposals}) : super._();
  @override
  AdminListProposals200Response rebuild(
          void Function(AdminListProposals200ResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminListProposals200ResponseBuilder toBuilder() =>
      AdminListProposals200ResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminListProposals200Response &&
        proposals == other.proposals;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, proposals.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminListProposals200Response')
          ..add('proposals', proposals))
        .toString();
  }
}

class AdminListProposals200ResponseBuilder
    implements
        Builder<AdminListProposals200Response,
            AdminListProposals200ResponseBuilder> {
  _$AdminListProposals200Response? _$v;

  ListBuilder<TemplateProposal>? _proposals;
  ListBuilder<TemplateProposal> get proposals =>
      _$this._proposals ??= ListBuilder<TemplateProposal>();
  set proposals(ListBuilder<TemplateProposal>? proposals) =>
      _$this._proposals = proposals;

  AdminListProposals200ResponseBuilder() {
    AdminListProposals200Response._defaults(this);
  }

  AdminListProposals200ResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _proposals = $v.proposals.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminListProposals200Response other) {
    _$v = other as _$AdminListProposals200Response;
  }

  @override
  void update(void Function(AdminListProposals200ResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminListProposals200Response build() => _build();

  _$AdminListProposals200Response _build() {
    _$AdminListProposals200Response _$result;
    try {
      _$result = _$v ??
          _$AdminListProposals200Response._(
            proposals: proposals.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'proposals';
        proposals.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AdminListProposals200Response', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
