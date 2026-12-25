// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_list.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceList extends SpaceList {
  @override
  final String totalBalanceMinor;
  @override
  final BuiltList<SpaceSummary> spaces;

  factory _$SpaceList([void Function(SpaceListBuilder)? updates]) =>
      (SpaceListBuilder()..update(updates))._build();

  _$SpaceList._({required this.totalBalanceMinor, required this.spaces})
      : super._();
  @override
  SpaceList rebuild(void Function(SpaceListBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceListBuilder toBuilder() => SpaceListBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceList &&
        totalBalanceMinor == other.totalBalanceMinor &&
        spaces == other.spaces;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, totalBalanceMinor.hashCode);
    _$hash = $jc(_$hash, spaces.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceList')
          ..add('totalBalanceMinor', totalBalanceMinor)
          ..add('spaces', spaces))
        .toString();
  }
}

class SpaceListBuilder implements Builder<SpaceList, SpaceListBuilder> {
  _$SpaceList? _$v;

  String? _totalBalanceMinor;
  String? get totalBalanceMinor => _$this._totalBalanceMinor;
  set totalBalanceMinor(String? totalBalanceMinor) =>
      _$this._totalBalanceMinor = totalBalanceMinor;

  ListBuilder<SpaceSummary>? _spaces;
  ListBuilder<SpaceSummary> get spaces =>
      _$this._spaces ??= ListBuilder<SpaceSummary>();
  set spaces(ListBuilder<SpaceSummary>? spaces) => _$this._spaces = spaces;

  SpaceListBuilder() {
    SpaceList._defaults(this);
  }

  SpaceListBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _totalBalanceMinor = $v.totalBalanceMinor;
      _spaces = $v.spaces.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceList other) {
    _$v = other as _$SpaceList;
  }

  @override
  void update(void Function(SpaceListBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceList build() => _build();

  _$SpaceList _build() {
    _$SpaceList _$result;
    try {
      _$result = _$v ??
          _$SpaceList._(
            totalBalanceMinor: BuiltValueNullFieldError.checkNotNull(
                totalBalanceMinor, r'SpaceList', 'totalBalanceMinor'),
            spaces: spaces.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'spaces';
        spaces.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SpaceList', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
