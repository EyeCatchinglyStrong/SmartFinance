// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'interpret_response_filter_merchants_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$InterpretResponseFilterMerchantsInner
    extends InterpretResponseFilterMerchantsInner {
  @override
  final String? merchantKey;
  @override
  final String? displayNameFa;
  @override
  final num? score;
  @override
  final String? categoryId;

  factory _$InterpretResponseFilterMerchantsInner(
          [void Function(InterpretResponseFilterMerchantsInnerBuilder)?
              updates]) =>
      (InterpretResponseFilterMerchantsInnerBuilder()..update(updates))
          ._build();

  _$InterpretResponseFilterMerchantsInner._(
      {this.merchantKey, this.displayNameFa, this.score, this.categoryId})
      : super._();
  @override
  InterpretResponseFilterMerchantsInner rebuild(
          void Function(InterpretResponseFilterMerchantsInnerBuilder)
              updates) =>
      (toBuilder()..update(updates)).build();

  @override
  InterpretResponseFilterMerchantsInnerBuilder toBuilder() =>
      InterpretResponseFilterMerchantsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InterpretResponseFilterMerchantsInner &&
        merchantKey == other.merchantKey &&
        displayNameFa == other.displayNameFa &&
        score == other.score &&
        categoryId == other.categoryId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, merchantKey.hashCode);
    _$hash = $jc(_$hash, displayNameFa.hashCode);
    _$hash = $jc(_$hash, score.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'InterpretResponseFilterMerchantsInner')
          ..add('merchantKey', merchantKey)
          ..add('displayNameFa', displayNameFa)
          ..add('score', score)
          ..add('categoryId', categoryId))
        .toString();
  }
}

class InterpretResponseFilterMerchantsInnerBuilder
    implements
        Builder<InterpretResponseFilterMerchantsInner,
            InterpretResponseFilterMerchantsInnerBuilder> {
  _$InterpretResponseFilterMerchantsInner? _$v;

  String? _merchantKey;
  String? get merchantKey => _$this._merchantKey;
  set merchantKey(String? merchantKey) => _$this._merchantKey = merchantKey;

  String? _displayNameFa;
  String? get displayNameFa => _$this._displayNameFa;
  set displayNameFa(String? displayNameFa) =>
      _$this._displayNameFa = displayNameFa;

  num? _score;
  num? get score => _$this._score;
  set score(num? score) => _$this._score = score;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  InterpretResponseFilterMerchantsInnerBuilder() {
    InterpretResponseFilterMerchantsInner._defaults(this);
  }

  InterpretResponseFilterMerchantsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _merchantKey = $v.merchantKey;
      _displayNameFa = $v.displayNameFa;
      _score = $v.score;
      _categoryId = $v.categoryId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InterpretResponseFilterMerchantsInner other) {
    _$v = other as _$InterpretResponseFilterMerchantsInner;
  }

  @override
  void update(
      void Function(InterpretResponseFilterMerchantsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InterpretResponseFilterMerchantsInner build() => _build();

  _$InterpretResponseFilterMerchantsInner _build() {
    final _$result = _$v ??
        _$InterpretResponseFilterMerchantsInner._(
          merchantKey: merchantKey,
          displayNameFa: displayNameFa,
          score: score,
          categoryId: categoryId,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
