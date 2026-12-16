// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prediction_dto_alternatives_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PredictionDtoAlternativesInner extends PredictionDtoAlternativesInner {
  @override
  final String categoryId;
  @override
  final num confidence;

  factory _$PredictionDtoAlternativesInner(
          [void Function(PredictionDtoAlternativesInnerBuilder)? updates]) =>
      (PredictionDtoAlternativesInnerBuilder()..update(updates))._build();

  _$PredictionDtoAlternativesInner._(
      {required this.categoryId, required this.confidence})
      : super._();
  @override
  PredictionDtoAlternativesInner rebuild(
          void Function(PredictionDtoAlternativesInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PredictionDtoAlternativesInnerBuilder toBuilder() =>
      PredictionDtoAlternativesInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PredictionDtoAlternativesInner &&
        categoryId == other.categoryId &&
        confidence == other.confidence;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, confidence.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PredictionDtoAlternativesInner')
          ..add('categoryId', categoryId)
          ..add('confidence', confidence))
        .toString();
  }
}

class PredictionDtoAlternativesInnerBuilder
    implements
        Builder<PredictionDtoAlternativesInner,
            PredictionDtoAlternativesInnerBuilder> {
  _$PredictionDtoAlternativesInner? _$v;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  num? _confidence;
  num? get confidence => _$this._confidence;
  set confidence(num? confidence) => _$this._confidence = confidence;

  PredictionDtoAlternativesInnerBuilder() {
    PredictionDtoAlternativesInner._defaults(this);
  }

  PredictionDtoAlternativesInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _categoryId = $v.categoryId;
      _confidence = $v.confidence;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PredictionDtoAlternativesInner other) {
    _$v = other as _$PredictionDtoAlternativesInner;
  }

  @override
  void update(void Function(PredictionDtoAlternativesInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PredictionDtoAlternativesInner build() => _build();

  _$PredictionDtoAlternativesInner _build() {
    final _$result = _$v ??
        _$PredictionDtoAlternativesInner._(
          categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId, r'PredictionDtoAlternativesInner', 'categoryId'),
          confidence: BuiltValueNullFieldError.checkNotNull(
              confidence, r'PredictionDtoAlternativesInner', 'confidence'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
