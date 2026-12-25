// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feedback_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$FeedbackRequest extends FeedbackRequest {
  @override
  final String merchantText;
  @override
  final String merchantKey;
  @override
  final String? fromCategoryId;
  @override
  final String toCategoryId;
  @override
  final String? fromLevel;
  @override
  final String? modelRef;
  @override
  final int taxonomyVersion;

  factory _$FeedbackRequest([void Function(FeedbackRequestBuilder)? updates]) =>
      (FeedbackRequestBuilder()..update(updates))._build();

  _$FeedbackRequest._(
      {required this.merchantText,
      required this.merchantKey,
      this.fromCategoryId,
      required this.toCategoryId,
      this.fromLevel,
      this.modelRef,
      required this.taxonomyVersion})
      : super._();
  @override
  FeedbackRequest rebuild(void Function(FeedbackRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  FeedbackRequestBuilder toBuilder() => FeedbackRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is FeedbackRequest &&
        merchantText == other.merchantText &&
        merchantKey == other.merchantKey &&
        fromCategoryId == other.fromCategoryId &&
        toCategoryId == other.toCategoryId &&
        fromLevel == other.fromLevel &&
        modelRef == other.modelRef &&
        taxonomyVersion == other.taxonomyVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, merchantText.hashCode);
    _$hash = $jc(_$hash, merchantKey.hashCode);
    _$hash = $jc(_$hash, fromCategoryId.hashCode);
    _$hash = $jc(_$hash, toCategoryId.hashCode);
    _$hash = $jc(_$hash, fromLevel.hashCode);
    _$hash = $jc(_$hash, modelRef.hashCode);
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'FeedbackRequest')
          ..add('merchantText', merchantText)
          ..add('merchantKey', merchantKey)
          ..add('fromCategoryId', fromCategoryId)
          ..add('toCategoryId', toCategoryId)
          ..add('fromLevel', fromLevel)
          ..add('modelRef', modelRef)
          ..add('taxonomyVersion', taxonomyVersion))
        .toString();
  }
}

class FeedbackRequestBuilder
    implements Builder<FeedbackRequest, FeedbackRequestBuilder> {
  _$FeedbackRequest? _$v;

  String? _merchantText;
  String? get merchantText => _$this._merchantText;
  set merchantText(String? merchantText) => _$this._merchantText = merchantText;

  String? _merchantKey;
  String? get merchantKey => _$this._merchantKey;
  set merchantKey(String? merchantKey) => _$this._merchantKey = merchantKey;

  String? _fromCategoryId;
  String? get fromCategoryId => _$this._fromCategoryId;
  set fromCategoryId(String? fromCategoryId) =>
      _$this._fromCategoryId = fromCategoryId;

  String? _toCategoryId;
  String? get toCategoryId => _$this._toCategoryId;
  set toCategoryId(String? toCategoryId) => _$this._toCategoryId = toCategoryId;

  String? _fromLevel;
  String? get fromLevel => _$this._fromLevel;
  set fromLevel(String? fromLevel) => _$this._fromLevel = fromLevel;

  String? _modelRef;
  String? get modelRef => _$this._modelRef;
  set modelRef(String? modelRef) => _$this._modelRef = modelRef;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  FeedbackRequestBuilder() {
    FeedbackRequest._defaults(this);
  }

  FeedbackRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _merchantText = $v.merchantText;
      _merchantKey = $v.merchantKey;
      _fromCategoryId = $v.fromCategoryId;
      _toCategoryId = $v.toCategoryId;
      _fromLevel = $v.fromLevel;
      _modelRef = $v.modelRef;
      _taxonomyVersion = $v.taxonomyVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(FeedbackRequest other) {
    _$v = other as _$FeedbackRequest;
  }

  @override
  void update(void Function(FeedbackRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  FeedbackRequest build() => _build();

  _$FeedbackRequest _build() {
    final _$result = _$v ??
        _$FeedbackRequest._(
          merchantText: BuiltValueNullFieldError.checkNotNull(
              merchantText, r'FeedbackRequest', 'merchantText'),
          merchantKey: BuiltValueNullFieldError.checkNotNull(
              merchantKey, r'FeedbackRequest', 'merchantKey'),
          fromCategoryId: fromCategoryId,
          toCategoryId: BuiltValueNullFieldError.checkNotNull(
              toCategoryId, r'FeedbackRequest', 'toCategoryId'),
          fromLevel: fromLevel,
          modelRef: modelRef,
          taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
              taxonomyVersion, r'FeedbackRequest', 'taxonomyVersion'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
