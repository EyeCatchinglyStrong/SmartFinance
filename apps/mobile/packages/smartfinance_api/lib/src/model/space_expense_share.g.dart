// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_expense_share.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SpaceExpenseShare extends SpaceExpenseShare {
  @override
  final String memberId;
  @override
  final String amountMinor;

  factory _$SpaceExpenseShare(
          [void Function(SpaceExpenseShareBuilder)? updates]) =>
      (SpaceExpenseShareBuilder()..update(updates))._build();

  _$SpaceExpenseShare._({required this.memberId, required this.amountMinor})
      : super._();
  @override
  SpaceExpenseShare rebuild(void Function(SpaceExpenseShareBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceExpenseShareBuilder toBuilder() =>
      SpaceExpenseShareBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceExpenseShare &&
        memberId == other.memberId &&
        amountMinor == other.amountMinor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, amountMinor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceExpenseShare')
          ..add('memberId', memberId)
          ..add('amountMinor', amountMinor))
        .toString();
  }
}

class SpaceExpenseShareBuilder
    implements Builder<SpaceExpenseShare, SpaceExpenseShareBuilder> {
  _$SpaceExpenseShare? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  String? _amountMinor;
  String? get amountMinor => _$this._amountMinor;
  set amountMinor(String? amountMinor) => _$this._amountMinor = amountMinor;

  SpaceExpenseShareBuilder() {
    SpaceExpenseShare._defaults(this);
  }

  SpaceExpenseShareBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amountMinor = $v.amountMinor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceExpenseShare other) {
    _$v = other as _$SpaceExpenseShare;
  }

  @override
  void update(void Function(SpaceExpenseShareBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceExpenseShare build() => _build();

  _$SpaceExpenseShare _build() {
    final _$result = _$v ??
        _$SpaceExpenseShare._(
          memberId: BuiltValueNullFieldError.checkNotNull(
              memberId, r'SpaceExpenseShare', 'memberId'),
          amountMinor: BuiltValueNullFieldError.checkNotNull(
              amountMinor, r'SpaceExpenseShare', 'amountMinor'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
