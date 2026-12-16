// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prediction_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$PredictionDto extends PredictionDto {
  @override
  final String itemId;
  @override
  final String? categoryId;
  @override
  final num confidence;
  @override
  final ClassLevelServer level;
  @override
  final String? modelId;
  @override
  final String? promptVersion;
  @override
  final BuiltList<PredictionDtoAlternativesInner>? alternatives;

  factory _$PredictionDto([void Function(PredictionDtoBuilder)? updates]) =>
      (PredictionDtoBuilder()..update(updates))._build();

  _$PredictionDto._(
      {required this.itemId,
      this.categoryId,
      required this.confidence,
      required this.level,
      this.modelId,
      this.promptVersion,
      this.alternatives})
      : super._();
  @override
  PredictionDto rebuild(void Function(PredictionDtoBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  PredictionDtoBuilder toBuilder() => PredictionDtoBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is PredictionDto &&
        itemId == other.itemId &&
        categoryId == other.categoryId &&
        confidence == other.confidence &&
        level == other.level &&
        modelId == other.modelId &&
        promptVersion == other.promptVersion &&
        alternatives == other.alternatives;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, itemId.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, confidence.hashCode);
    _$hash = $jc(_$hash, level.hashCode);
    _$hash = $jc(_$hash, modelId.hashCode);
    _$hash = $jc(_$hash, promptVersion.hashCode);
    _$hash = $jc(_$hash, alternatives.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'PredictionDto')
          ..add('itemId', itemId)
          ..add('categoryId', categoryId)
          ..add('confidence', confidence)
          ..add('level', level)
          ..add('modelId', modelId)
          ..add('promptVersion', promptVersion)
          ..add('alternatives', alternatives))
        .toString();
  }
}

class PredictionDtoBuilder
    implements Builder<PredictionDto, PredictionDtoBuilder> {
  _$PredictionDto? _$v;

  String? _itemId;
  String? get itemId => _$this._itemId;
  set itemId(String? itemId) => _$this._itemId = itemId;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  num? _confidence;
  num? get confidence => _$this._confidence;
  set confidence(num? confidence) => _$this._confidence = confidence;

  ClassLevelServer? _level;
  ClassLevelServer? get level => _$this._level;
  set level(ClassLevelServer? level) => _$this._level = level;

  String? _modelId;
  String? get modelId => _$this._modelId;
  set modelId(String? modelId) => _$this._modelId = modelId;

  String? _promptVersion;
  String? get promptVersion => _$this._promptVersion;
  set promptVersion(String? promptVersion) =>
      _$this._promptVersion = promptVersion;

  ListBuilder<PredictionDtoAlternativesInner>? _alternatives;
  ListBuilder<PredictionDtoAlternativesInner> get alternatives =>
      _$this._alternatives ??= ListBuilder<PredictionDtoAlternativesInner>();
  set alternatives(ListBuilder<PredictionDtoAlternativesInner>? alternatives) =>
      _$this._alternatives = alternatives;

  PredictionDtoBuilder() {
    PredictionDto._defaults(this);
  }

  PredictionDtoBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _itemId = $v.itemId;
      _categoryId = $v.categoryId;
      _confidence = $v.confidence;
      _level = $v.level;
      _modelId = $v.modelId;
      _promptVersion = $v.promptVersion;
      _alternatives = $v.alternatives?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(PredictionDto other) {
    _$v = other as _$PredictionDto;
  }

  @override
  void update(void Function(PredictionDtoBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  PredictionDto build() => _build();

  _$PredictionDto _build() {
    _$PredictionDto _$result;
    try {
      _$result = _$v ??
          _$PredictionDto._(
            itemId: BuiltValueNullFieldError.checkNotNull(
                itemId, r'PredictionDto', 'itemId'),
            categoryId: categoryId,
            confidence: BuiltValueNullFieldError.checkNotNull(
                confidence, r'PredictionDto', 'confidence'),
            level: BuiltValueNullFieldError.checkNotNull(
                level, r'PredictionDto', 'level'),
            modelId: modelId,
            promptVersion: promptVersion,
            alternatives: _alternatives?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'alternatives';
        _alternatives?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'PredictionDto', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
