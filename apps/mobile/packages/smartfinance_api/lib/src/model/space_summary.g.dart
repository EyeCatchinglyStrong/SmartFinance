// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_summary.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceSummary extends SpaceSummary {
  @override
  final String id;
  @override
  final String name;
  @override
  final int memberCount;
  @override
  final String myBalanceMinor;
  @override
  final String totalSpentMinor;
  @override
  final SpaceSummaryLastExpense? lastExpense;
  @override
  final DateTime updatedAt;

  factory _$SpaceSummary([void Function(SpaceSummaryBuilder)? updates]) =>
      (SpaceSummaryBuilder()..update(updates))._build();

  _$SpaceSummary._(
      {required this.id,
      required this.name,
      required this.memberCount,
      required this.myBalanceMinor,
      required this.totalSpentMinor,
      this.lastExpense,
      required this.updatedAt})
      : super._();
  @override
  SpaceSummary rebuild(void Function(SpaceSummaryBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceSummaryBuilder toBuilder() => SpaceSummaryBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceSummary &&
        id == other.id &&
        name == other.name &&
        memberCount == other.memberCount &&
        myBalanceMinor == other.myBalanceMinor &&
        totalSpentMinor == other.totalSpentMinor &&
        lastExpense == other.lastExpense &&
        updatedAt == other.updatedAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, memberCount.hashCode);
    _$hash = $jc(_$hash, myBalanceMinor.hashCode);
    _$hash = $jc(_$hash, totalSpentMinor.hashCode);
    _$hash = $jc(_$hash, lastExpense.hashCode);
    _$hash = $jc(_$hash, updatedAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceSummary')
          ..add('id', id)
          ..add('name', name)
          ..add('memberCount', memberCount)
          ..add('myBalanceMinor', myBalanceMinor)
          ..add('totalSpentMinor', totalSpentMinor)
          ..add('lastExpense', lastExpense)
          ..add('updatedAt', updatedAt))
        .toString();
  }
}

class SpaceSummaryBuilder
    implements Builder<SpaceSummary, SpaceSummaryBuilder> {
  _$SpaceSummary? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  int? _memberCount;
  int? get memberCount => _$this._memberCount;
  set memberCount(int? memberCount) => _$this._memberCount = memberCount;

  String? _myBalanceMinor;
  String? get myBalanceMinor => _$this._myBalanceMinor;
  set myBalanceMinor(String? myBalanceMinor) =>
      _$this._myBalanceMinor = myBalanceMinor;

  String? _totalSpentMinor;
  String? get totalSpentMinor => _$this._totalSpentMinor;
  set totalSpentMinor(String? totalSpentMinor) =>
      _$this._totalSpentMinor = totalSpentMinor;

  SpaceSummaryLastExpenseBuilder? _lastExpense;
  SpaceSummaryLastExpenseBuilder get lastExpense =>
      _$this._lastExpense ??= SpaceSummaryLastExpenseBuilder();
  set lastExpense(SpaceSummaryLastExpenseBuilder? lastExpense) =>
      _$this._lastExpense = lastExpense;

  DateTime? _updatedAt;
  DateTime? get updatedAt => _$this._updatedAt;
  set updatedAt(DateTime? updatedAt) => _$this._updatedAt = updatedAt;

  SpaceSummaryBuilder() {
    SpaceSummary._defaults(this);
  }

  SpaceSummaryBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _memberCount = $v.memberCount;
      _myBalanceMinor = $v.myBalanceMinor;
      _totalSpentMinor = $v.totalSpentMinor;
      _lastExpense = $v.lastExpense?.toBuilder();
      _updatedAt = $v.updatedAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceSummary other) {
    _$v = other as _$SpaceSummary;
  }

  @override
  void update(void Function(SpaceSummaryBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceSummary build() => _build();

  _$SpaceSummary _build() {
    _$SpaceSummary _$result;
    try {
      _$result = _$v ??
          _$SpaceSummary._(
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'SpaceSummary', 'id'),
            name: BuiltValueNullFieldError.checkNotNull(
                name, r'SpaceSummary', 'name'),
            memberCount: BuiltValueNullFieldError.checkNotNull(
                memberCount, r'SpaceSummary', 'memberCount'),
            myBalanceMinor: BuiltValueNullFieldError.checkNotNull(
                myBalanceMinor, r'SpaceSummary', 'myBalanceMinor'),
            totalSpentMinor: BuiltValueNullFieldError.checkNotNull(
                totalSpentMinor, r'SpaceSummary', 'totalSpentMinor'),
            lastExpense: _lastExpense?.build(),
            updatedAt: BuiltValueNullFieldError.checkNotNull(
                updatedAt, r'SpaceSummary', 'updatedAt'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'lastExpense';
        _lastExpense?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SpaceSummary', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
