// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_summary_last_expense.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceSummaryLastExpense extends SpaceSummaryLastExpense {
  @override
  final String? description;
  @override
  final String? paidByNickname;

  factory _$SpaceSummaryLastExpense(
          [void Function(SpaceSummaryLastExpenseBuilder)? updates]) =>
      (SpaceSummaryLastExpenseBuilder()..update(updates))._build();

  _$SpaceSummaryLastExpense._({this.description, this.paidByNickname})
      : super._();
  @override
  SpaceSummaryLastExpense rebuild(
          void Function(SpaceSummaryLastExpenseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceSummaryLastExpenseBuilder toBuilder() =>
      SpaceSummaryLastExpenseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceSummaryLastExpense &&
        description == other.description &&
        paidByNickname == other.paidByNickname;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, paidByNickname.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceSummaryLastExpense')
          ..add('description', description)
          ..add('paidByNickname', paidByNickname))
        .toString();
  }
}

class SpaceSummaryLastExpenseBuilder
    implements
        Builder<SpaceSummaryLastExpense, SpaceSummaryLastExpenseBuilder> {
  _$SpaceSummaryLastExpense? _$v;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  String? _paidByNickname;
  String? get paidByNickname => _$this._paidByNickname;
  set paidByNickname(String? paidByNickname) =>
      _$this._paidByNickname = paidByNickname;

  SpaceSummaryLastExpenseBuilder() {
    SpaceSummaryLastExpense._defaults(this);
  }

  SpaceSummaryLastExpenseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _description = $v.description;
      _paidByNickname = $v.paidByNickname;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceSummaryLastExpense other) {
    _$v = other as _$SpaceSummaryLastExpense;
  }

  @override
  void update(void Function(SpaceSummaryLastExpenseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceSummaryLastExpense build() => _build();

  _$SpaceSummaryLastExpense _build() {
    final _$result = _$v ??
        _$SpaceSummaryLastExpense._(
          description: description,
          paidByNickname: paidByNickname,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
