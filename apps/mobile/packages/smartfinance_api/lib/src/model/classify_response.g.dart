// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classify_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ClassifyResponse extends ClassifyResponse {
  @override
  final BuiltList<PredictionDto> predictions;

  factory _$ClassifyResponse(
          [void Function(ClassifyResponseBuilder)? updates]) =>
      (ClassifyResponseBuilder()..update(updates))._build();

  _$ClassifyResponse._({required this.predictions}) : super._();
  @override
  ClassifyResponse rebuild(void Function(ClassifyResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ClassifyResponseBuilder toBuilder() =>
      ClassifyResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ClassifyResponse && predictions == other.predictions;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, predictions.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ClassifyResponse')
          ..add('predictions', predictions))
        .toString();
  }
}

class ClassifyResponseBuilder
    implements Builder<ClassifyResponse, ClassifyResponseBuilder> {
  _$ClassifyResponse? _$v;

  ListBuilder<PredictionDto>? _predictions;
  ListBuilder<PredictionDto> get predictions =>
      _$this._predictions ??= ListBuilder<PredictionDto>();
  set predictions(ListBuilder<PredictionDto>? predictions) =>
      _$this._predictions = predictions;

  ClassifyResponseBuilder() {
    ClassifyResponse._defaults(this);
  }

  ClassifyResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _predictions = $v.predictions.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ClassifyResponse other) {
    _$v = other as _$ClassifyResponse;
  }

  @override
  void update(void Function(ClassifyResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ClassifyResponse build() => _build();

  _$ClassifyResponse _build() {
    _$ClassifyResponse _$result;
    try {
      _$result = _$v ??
          _$ClassifyResponse._(
            predictions: predictions.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'predictions';
        predictions.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ClassifyResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
