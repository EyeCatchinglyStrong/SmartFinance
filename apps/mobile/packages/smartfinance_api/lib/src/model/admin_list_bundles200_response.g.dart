// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_list_bundles200_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminListBundles200Response extends AdminListBundles200Response {
  @override
  final BuiltList<BundleInfo> bundles;

  factory _$AdminListBundles200Response(
          [void Function(AdminListBundles200ResponseBuilder)? updates]) =>
      (AdminListBundles200ResponseBuilder()..update(updates))._build();

  _$AdminListBundles200Response._({required this.bundles}) : super._();
  @override
  AdminListBundles200Response rebuild(
          void Function(AdminListBundles200ResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminListBundles200ResponseBuilder toBuilder() =>
      AdminListBundles200ResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminListBundles200Response && bundles == other.bundles;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, bundles.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminListBundles200Response')
          ..add('bundles', bundles))
        .toString();
  }
}

class AdminListBundles200ResponseBuilder
    implements
        Builder<AdminListBundles200Response,
            AdminListBundles200ResponseBuilder> {
  _$AdminListBundles200Response? _$v;

  ListBuilder<BundleInfo>? _bundles;
  ListBuilder<BundleInfo> get bundles =>
      _$this._bundles ??= ListBuilder<BundleInfo>();
  set bundles(ListBuilder<BundleInfo>? bundles) => _$this._bundles = bundles;

  AdminListBundles200ResponseBuilder() {
    AdminListBundles200Response._defaults(this);
  }

  AdminListBundles200ResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _bundles = $v.bundles.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminListBundles200Response other) {
    _$v = other as _$AdminListBundles200Response;
  }

  @override
  void update(void Function(AdminListBundles200ResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminListBundles200Response build() => _build();

  _$AdminListBundles200Response _build() {
    _$AdminListBundles200Response _$result;
    try {
      _$result = _$v ??
          _$AdminListBundles200Response._(
            bundles: bundles.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'bundles';
        bundles.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'AdminListBundles200Response', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
