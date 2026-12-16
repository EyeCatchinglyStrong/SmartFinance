// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_list_drafts200_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminListDrafts200Response extends AdminListDrafts200Response {
  @override
  final BuiltList<TemplateDraft> drafts;

  factory _$AdminListDrafts200Response(
          [void Function(AdminListDrafts200ResponseBuilder)? updates]) =>
      (AdminListDrafts200ResponseBuilder()..update(updates))._build();

  _$AdminListDrafts200Response._({required this.drafts}) : super._();
  @override
  AdminListDrafts200Response rebuild(
          void Function(AdminListDrafts200ResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminListDrafts200ResponseBuilder toBuilder() =>
      AdminListDrafts200ResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminListDrafts200Response && drafts == other.drafts;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, drafts.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminListDrafts200Response')
          ..add('drafts', drafts))
        .toString();
  }
}

class AdminListDrafts200ResponseBuilder
    implements
        Builder<AdminListDrafts200Response, AdminListDrafts200ResponseBuilder> {
  _$AdminListDrafts200Response? _$v;

  ListBuilder<TemplateDraft>? _drafts;
  ListBuilder<TemplateDraft> get drafts =>
      _$this._drafts ??= ListBuilder<TemplateDraft>();
  set drafts(ListBuilder<TemplateDraft>? drafts) => _$this._drafts = drafts;

  AdminListDrafts200ResponseBuilder() {
    AdminListDrafts200Response._defaults(this);
  }

  AdminListDrafts200ResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _drafts = $v.drafts.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminListDrafts200Response other) {
    _$v = other as _$AdminListDrafts200Response;
  }

  @override
  void update(void Function(AdminListDrafts200ResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminListDrafts200Response build() => _build();

  _$AdminListDrafts200Response _build() {
    _$AdminListDrafts200Response _$result;
    try {
      _$result = _$v ??
          _$AdminListDrafts200Response._(
            drafts: drafts.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'drafts';
        drafts.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AdminListDrafts200Response', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
