// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_category_total.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DashboardCategoryTotal extends DashboardCategoryTotal {
  @override
  final String categoryId;
  @override
  final String expenseMinor;
  @override
  final int count;

  factory _$DashboardCategoryTotal(
          [void Function(DashboardCategoryTotalBuilder)? updates]) =>
      (DashboardCategoryTotalBuilder()..update(updates))._build();

  _$DashboardCategoryTotal._(
      {required this.categoryId,
      required this.expenseMinor,
      required this.count})
      : super._();
  @override
  DashboardCategoryTotal rebuild(
          void Function(DashboardCategoryTotalBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DashboardCategoryTotalBuilder toBuilder() =>
      DashboardCategoryTotalBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DashboardCategoryTotal &&
        categoryId == other.categoryId &&
        expenseMinor == other.expenseMinor &&
        count == other.count;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, expenseMinor.hashCode);
    _$hash = $jc(_$hash, count.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DashboardCategoryTotal')
          ..add('categoryId', categoryId)
          ..add('expenseMinor', expenseMinor)
          ..add('count', count))
        .toString();
  }
}

class DashboardCategoryTotalBuilder
    implements Builder<DashboardCategoryTotal, DashboardCategoryTotalBuilder> {
  _$DashboardCategoryTotal? _$v;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  String? _expenseMinor;
  String? get expenseMinor => _$this._expenseMinor;
  set expenseMinor(String? expenseMinor) => _$this._expenseMinor = expenseMinor;

  int? _count;
  int? get count => _$this._count;
  set count(int? count) => _$this._count = count;

  DashboardCategoryTotalBuilder() {
    DashboardCategoryTotal._defaults(this);
  }

  DashboardCategoryTotalBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _categoryId = $v.categoryId;
      _expenseMinor = $v.expenseMinor;
      _count = $v.count;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DashboardCategoryTotal other) {
    _$v = other as _$DashboardCategoryTotal;
  }

  @override
  void update(void Function(DashboardCategoryTotalBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DashboardCategoryTotal build() => _build();

  _$DashboardCategoryTotal _build() {
    final _$result = _$v ??
        _$DashboardCategoryTotal._(
          categoryId: BuiltValueNullFieldError.checkNotNull(
              categoryId, r'DashboardCategoryTotal', 'categoryId'),
          expenseMinor: BuiltValueNullFieldError.checkNotNull(
              expenseMinor, r'DashboardCategoryTotal', 'expenseMinor'),
          count: BuiltValueNullFieldError.checkNotNull(
              count, r'DashboardCategoryTotal', 'count'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
