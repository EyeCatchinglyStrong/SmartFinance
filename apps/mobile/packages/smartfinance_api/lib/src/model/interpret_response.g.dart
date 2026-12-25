// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'interpret_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$InterpretResponse extends InterpretResponse {
  @override
  final InterpretResponseFilter filter;
  @override
  final String explanationFa;
  @override
  final num confidence;
  @override
  final String? modelId;
  @override
  final String? promptVersion;

  factory _$InterpretResponse(
          [void Function(InterpretResponseBuilder)? updates]) =>
      (InterpretResponseBuilder()..update(updates))._build();

  _$InterpretResponse._(
      {required this.filter,
      required this.explanationFa,
      required this.confidence,
      this.modelId,
      this.promptVersion})
      : super._();
  @override
  InterpretResponse rebuild(void Function(InterpretResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  InterpretResponseBuilder toBuilder() =>
      InterpretResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InterpretResponse &&
        filter == other.filter &&
        explanationFa == other.explanationFa &&
        confidence == other.confidence &&
        modelId == other.modelId &&
        promptVersion == other.promptVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, filter.hashCode);
    _$hash = $jc(_$hash, explanationFa.hashCode);
    _$hash = $jc(_$hash, confidence.hashCode);
    _$hash = $jc(_$hash, modelId.hashCode);
    _$hash = $jc(_$hash, promptVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'InterpretResponse')
          ..add('filter', filter)
          ..add('explanationFa', explanationFa)
          ..add('confidence', confidence)
          ..add('modelId', modelId)
          ..add('promptVersion', promptVersion))
        .toString();
  }
}

class InterpretResponseBuilder
    implements Builder<InterpretResponse, InterpretResponseBuilder> {
  _$InterpretResponse? _$v;

  InterpretResponseFilterBuilder? _filter;
  InterpretResponseFilterBuilder get filter =>
      _$this._filter ??= InterpretResponseFilterBuilder();
  set filter(InterpretResponseFilterBuilder? filter) => _$this._filter = filter;

  String? _explanationFa;
  String? get explanationFa => _$this._explanationFa;
  set explanationFa(String? explanationFa) =>
      _$this._explanationFa = explanationFa;

  num? _confidence;
  num? get confidence => _$this._confidence;
  set confidence(num? confidence) => _$this._confidence = confidence;

  String? _modelId;
  String? get modelId => _$this._modelId;
  set modelId(String? modelId) => _$this._modelId = modelId;

  String? _promptVersion;
  String? get promptVersion => _$this._promptVersion;
  set promptVersion(String? promptVersion) =>
      _$this._promptVersion = promptVersion;

  InterpretResponseBuilder() {
    InterpretResponse._defaults(this);
  }

  InterpretResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _filter = $v.filter.toBuilder();
      _explanationFa = $v.explanationFa;
      _confidence = $v.confidence;
      _modelId = $v.modelId;
      _promptVersion = $v.promptVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InterpretResponse other) {
    _$v = other as _$InterpretResponse;
  }

  @override
  void update(void Function(InterpretResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InterpretResponse build() => _build();

  _$InterpretResponse _build() {
    _$InterpretResponse _$result;
    try {
      _$result = _$v ??
          _$InterpretResponse._(
            filter: filter.build(),
            explanationFa: BuiltValueNullFieldError.checkNotNull(
                explanationFa, r'InterpretResponse', 'explanationFa'),
            confidence: BuiltValueNullFieldError.checkNotNull(
                confidence, r'InterpretResponse', 'confidence'),
            modelId: modelId,
            promptVersion: promptVersion,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'filter';
        filter.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'InterpretResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
