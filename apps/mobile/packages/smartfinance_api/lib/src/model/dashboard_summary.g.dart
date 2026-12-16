// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_summary.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$DashboardSummary extends DashboardSummary {
  @override
  final int month;
  @override
  final String currency;
  @override
  final String incomeMinor;
  @override
  final String expenseMinor;
  @override
  final BuiltList<DashboardCategoryTotal> categories;

  factory _$DashboardSummary(
          [void Function(DashboardSummaryBuilder)? updates]) =>
      (DashboardSummaryBuilder()..update(updates))._build();

  _$DashboardSummary._(
      {required this.month,
      required this.currency,
      required this.incomeMinor,
      required this.expenseMinor,
      required this.categories})
      : super._();
  @override
  DashboardSummary rebuild(void Function(DashboardSummaryBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  DashboardSummaryBuilder toBuilder() =>
      DashboardSummaryBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is DashboardSummary &&
        month == other.month &&
        currency == other.currency &&
        incomeMinor == other.incomeMinor &&
        expenseMinor == other.expenseMinor &&
        categories == other.categories;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, month.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, incomeMinor.hashCode);
    _$hash = $jc(_$hash, expenseMinor.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'DashboardSummary')
          ..add('month', month)
          ..add('currency', currency)
          ..add('incomeMinor', incomeMinor)
          ..add('expenseMinor', expenseMinor)
          ..add('categories', categories))
        .toString();
  }
}

class DashboardSummaryBuilder
    implements Builder<DashboardSummary, DashboardSummaryBuilder> {
  _$DashboardSummary? _$v;

  int? _month;
  int? get month => _$this._month;
  set month(int? month) => _$this._month = month;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  String? _incomeMinor;
  String? get incomeMinor => _$this._incomeMinor;
  set incomeMinor(String? incomeMinor) => _$this._incomeMinor = incomeMinor;

  String? _expenseMinor;
  String? get expenseMinor => _$this._expenseMinor;
  set expenseMinor(String? expenseMinor) => _$this._expenseMinor = expenseMinor;

  ListBuilder<DashboardCategoryTotal>? _categories;
  ListBuilder<DashboardCategoryTotal> get categories =>
      _$this._categories ??= ListBuilder<DashboardCategoryTotal>();
  set categories(ListBuilder<DashboardCategoryTotal>? categories) =>
      _$this._categories = categories;

  DashboardSummaryBuilder() {
    DashboardSummary._defaults(this);
  }

  DashboardSummaryBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _month = $v.month;
      _currency = $v.currency;
      _incomeMinor = $v.incomeMinor;
      _expenseMinor = $v.expenseMinor;
      _categories = $v.categories.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(DashboardSummary other) {
    _$v = other as _$DashboardSummary;
  }

  @override
  void update(void Function(DashboardSummaryBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  DashboardSummary build() => _build();

  _$DashboardSummary _build() {
    _$DashboardSummary _$result;
    try {
      _$result = _$v ??
          _$DashboardSummary._(
            month: BuiltValueNullFieldError.checkNotNull(
                month, r'DashboardSummary', 'month'),
            currency: BuiltValueNullFieldError.checkNotNull(
                currency, r'DashboardSummary', 'currency'),
            incomeMinor: BuiltValueNullFieldError.checkNotNull(
                incomeMinor, r'DashboardSummary', 'incomeMinor'),
            expenseMinor: BuiltValueNullFieldError.checkNotNull(
                expenseMinor, r'DashboardSummary', 'expenseMinor'),
            categories: categories.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'categories';
        categories.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'DashboardSummary', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
