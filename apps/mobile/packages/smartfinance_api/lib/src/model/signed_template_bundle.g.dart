// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'signed_template_bundle.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SignedTemplateBundle extends SignedTemplateBundle {
  @override
  final int bundleVersion;
  @override
  final int taxonomyVersion;
  @override
  final String keyId;
  @override
  final String signature;
  @override
  final DateTime publishedAt;
  @override
  final String bundle;

  factory _$SignedTemplateBundle(
          [void Function(SignedTemplateBundleBuilder)? updates]) =>
      (SignedTemplateBundleBuilder()..update(updates))._build();

  _$SignedTemplateBundle._(
      {required this.bundleVersion,
      required this.taxonomyVersion,
      required this.keyId,
      required this.signature,
      required this.publishedAt,
      required this.bundle})
      : super._();
  @override
  SignedTemplateBundle rebuild(
          void Function(SignedTemplateBundleBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SignedTemplateBundleBuilder toBuilder() =>
      SignedTemplateBundleBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SignedTemplateBundle &&
        bundleVersion == other.bundleVersion &&
        taxonomyVersion == other.taxonomyVersion &&
        keyId == other.keyId &&
        signature == other.signature &&
        publishedAt == other.publishedAt &&
        bundle == other.bundle;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, bundleVersion.hashCode);
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jc(_$hash, keyId.hashCode);
    _$hash = $jc(_$hash, signature.hashCode);
    _$hash = $jc(_$hash, publishedAt.hashCode);
    _$hash = $jc(_$hash, bundle.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SignedTemplateBundle')
          ..add('bundleVersion', bundleVersion)
          ..add('taxonomyVersion', taxonomyVersion)
          ..add('keyId', keyId)
          ..add('signature', signature)
          ..add('publishedAt', publishedAt)
          ..add('bundle', bundle))
        .toString();
  }
}

class SignedTemplateBundleBuilder
    implements Builder<SignedTemplateBundle, SignedTemplateBundleBuilder> {
  _$SignedTemplateBundle? _$v;

  int? _bundleVersion;
  int? get bundleVersion => _$this._bundleVersion;
  set bundleVersion(int? bundleVersion) =>
      _$this._bundleVersion = bundleVersion;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  String? _keyId;
  String? get keyId => _$this._keyId;
  set keyId(String? keyId) => _$this._keyId = keyId;

  String? _signature;
  String? get signature => _$this._signature;
  set signature(String? signature) => _$this._signature = signature;

  DateTime? _publishedAt;
  DateTime? get publishedAt => _$this._publishedAt;
  set publishedAt(DateTime? publishedAt) => _$this._publishedAt = publishedAt;

  String? _bundle;
  String? get bundle => _$this._bundle;
  set bundle(String? bundle) => _$this._bundle = bundle;

  SignedTemplateBundleBuilder() {
    SignedTemplateBundle._defaults(this);
  }

  SignedTemplateBundleBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _bundleVersion = $v.bundleVersion;
      _taxonomyVersion = $v.taxonomyVersion;
      _keyId = $v.keyId;
      _signature = $v.signature;
      _publishedAt = $v.publishedAt;
      _bundle = $v.bundle;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SignedTemplateBundle other) {
    _$v = other as _$SignedTemplateBundle;
  }

  @override
  void update(void Function(SignedTemplateBundleBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SignedTemplateBundle build() => _build();

  _$SignedTemplateBundle _build() {
    final _$result = _$v ??
        _$SignedTemplateBundle._(
          bundleVersion: BuiltValueNullFieldError.checkNotNull(
              bundleVersion, r'SignedTemplateBundle', 'bundleVersion'),
          taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
              taxonomyVersion, r'SignedTemplateBundle', 'taxonomyVersion'),
          keyId: BuiltValueNullFieldError.checkNotNull(
              keyId, r'SignedTemplateBundle', 'keyId'),
          signature: BuiltValueNullFieldError.checkNotNull(
              signature, r'SignedTemplateBundle', 'signature'),
          publishedAt: BuiltValueNullFieldError.checkNotNull(
              publishedAt, r'SignedTemplateBundle', 'publishedAt'),
          bundle: BuiltValueNullFieldError.checkNotNull(
              bundle, r'SignedTemplateBundle', 'bundle'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
