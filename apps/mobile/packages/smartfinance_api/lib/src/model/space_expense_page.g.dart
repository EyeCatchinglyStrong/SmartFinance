// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_expense_page.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceExpensePage extends SpaceExpensePage {
  @override
  final BuiltList<SpaceExpense> items;
  @override
  final String? nextCursor;

  factory _$SpaceExpensePage(
          [void Function(SpaceExpensePageBuilder)? updates]) =>
      (SpaceExpensePageBuilder()..update(updates))._build();

  _$SpaceExpensePage._({required this.items, this.nextCursor}) : super._();
  @override
  SpaceExpensePage rebuild(void Function(SpaceExpensePageBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceExpensePageBuilder toBuilder() =>
      SpaceExpensePageBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceExpensePage &&
        items == other.items &&
        nextCursor == other.nextCursor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, items.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceExpensePage')
          ..add('items', items)
          ..add('nextCursor', nextCursor))
        .toString();
  }
}

class SpaceExpensePageBuilder
    implements Builder<SpaceExpensePage, SpaceExpensePageBuilder> {
  _$SpaceExpensePage? _$v;

  ListBuilder<SpaceExpense>? _items;
  ListBuilder<SpaceExpense> get items =>
      _$this._items ??= ListBuilder<SpaceExpense>();
  set items(ListBuilder<SpaceExpense>? items) => _$this._items = items;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  SpaceExpensePageBuilder() {
    SpaceExpensePage._defaults(this);
  }

  SpaceExpensePageBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _items = $v.items.toBuilder();
      _nextCursor = $v.nextCursor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceExpensePage other) {
    _$v = other as _$SpaceExpensePage;
  }

  @override
  void update(void Function(SpaceExpensePageBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceExpensePage build() => _build();

  _$SpaceExpensePage _build() {
    _$SpaceExpensePage _$result;
    try {
      _$result = _$v ??
          _$SpaceExpensePage._(
            items: items.build(),
            nextCursor: nextCursor,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'items';
        items.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SpaceExpensePage', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
