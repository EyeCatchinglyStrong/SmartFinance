// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quality_stats_levels_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$QualityStatsLevelsInner extends QualityStatsLevelsInner {
  @override
  final String level;
  @override
  final int shareBp;

  factory _$QualityStatsLevelsInner(
          [void Function(QualityStatsLevelsInnerBuilder)? updates]) =>
      (QualityStatsLevelsInnerBuilder()..update(updates))._build();

  _$QualityStatsLevelsInner._({required this.level, required this.shareBp})
      : super._();
  @override
  QualityStatsLevelsInner rebuild(
          void Function(QualityStatsLevelsInnerBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  QualityStatsLevelsInnerBuilder toBuilder() =>
      QualityStatsLevelsInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is QualityStatsLevelsInner &&
        level == other.level &&
        shareBp == other.shareBp;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, level.hashCode);
    _$hash = $jc(_$hash, shareBp.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'QualityStatsLevelsInner')
          ..add('level', level)
          ..add('shareBp', shareBp))
        .toString();
  }
}

class QualityStatsLevelsInnerBuilder
    implements
        Builder<QualityStatsLevelsInner, QualityStatsLevelsInnerBuilder> {
  _$QualityStatsLevelsInner? _$v;

  String? _level;
  String? get level => _$this._level;
  set level(String? level) => _$this._level = level;

  int? _shareBp;
  int? get shareBp => _$this._shareBp;
  set shareBp(int? shareBp) => _$this._shareBp = shareBp;

  QualityStatsLevelsInnerBuilder() {
    QualityStatsLevelsInner._defaults(this);
  }

  QualityStatsLevelsInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _level = $v.level;
      _shareBp = $v.shareBp;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(QualityStatsLevelsInner other) {
    _$v = other as _$QualityStatsLevelsInner;
  }

  @override
  void update(void Function(QualityStatsLevelsInnerBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  QualityStatsLevelsInner build() => _build();

  _$QualityStatsLevelsInner _build() {
    final _$result = _$v ??
        _$QualityStatsLevelsInner._(
          level: BuiltValueNullFieldError.checkNotNull(
              level, r'QualityStatsLevelsInner', 'level'),
          shareBp: BuiltValueNullFieldError.checkNotNull(
              shareBp, r'QualityStatsLevelsInner', 'shareBp'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
