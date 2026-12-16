// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'publish_bundle_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PublishBundleRequest extends PublishBundleRequest {
  @override
  final BuiltList<String> draftIds;
  @override
  final String totp;
  @override
  final int expectedActiveVersion;

  factory _$PublishBundleRequest(
          [void Function(PublishBundleRequestBuilder)? updates]) =>
      (PublishBundleRequestBuilder()..update(updates))._build();

  _$PublishBundleRequest._(
      {required this.draftIds,
      required this.totp,
      required this.expectedActiveVersion})
      : super._();
  @override
  PublishBundleRequest rebuild(
          void Function(PublishBundleRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PublishBundleRequestBuilder toBuilder() =>
      PublishBundleRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PublishBundleRequest &&
        draftIds == other.draftIds &&
        totp == other.totp &&
        expectedActiveVersion == other.expectedActiveVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, draftIds.hashCode);
    _$hash = $jc(_$hash, totp.hashCode);
    _$hash = $jc(_$hash, expectedActiveVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PublishBundleRequest')
          ..add('draftIds', draftIds)
          ..add('totp', totp)
          ..add('expectedActiveVersion', expectedActiveVersion))
        .toString();
  }
}

class PublishBundleRequestBuilder
    implements Builder<PublishBundleRequest, PublishBundleRequestBuilder> {
  _$PublishBundleRequest? _$v;

  ListBuilder<String>? _draftIds;
  ListBuilder<String> get draftIds =>
      _$this._draftIds ??= ListBuilder<String>();
  set draftIds(ListBuilder<String>? draftIds) => _$this._draftIds = draftIds;

  String? _totp;
  String? get totp => _$this._totp;
  set totp(String? totp) => _$this._totp = totp;

  int? _expectedActiveVersion;
  int? get expectedActiveVersion => _$this._expectedActiveVersion;
  set expectedActiveVersion(int? expectedActiveVersion) =>
      _$this._expectedActiveVersion = expectedActiveVersion;

  PublishBundleRequestBuilder() {
    PublishBundleRequest._defaults(this);
  }

  PublishBundleRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _draftIds = $v.draftIds.toBuilder();
      _totp = $v.totp;
      _expectedActiveVersion = $v.expectedActiveVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PublishBundleRequest other) {
    _$v = other as _$PublishBundleRequest;
  }

  @override
  void update(void Function(PublishBundleRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PublishBundleRequest build() => _build();

  _$PublishBundleRequest _build() {
    _$PublishBundleRequest _$result;
    try {
      _$result = _$v ??
          _$PublishBundleRequest._(
            draftIds: draftIds.build(),
            totp: BuiltValueNullFieldError.checkNotNull(
                totp, r'PublishBundleRequest', 'totp'),
            expectedActiveVersion: BuiltValueNullFieldError.checkNotNull(
                expectedActiveVersion,
                r'PublishBundleRequest',
                'expectedActiveVersion'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'draftIds';
        draftIds.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'PublishBundleRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
