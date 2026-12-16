// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settlement_plan.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SettlementPlan extends SettlementPlan {
  @override
  final BuiltList<SettlementTransfer> transfers;

  factory _$SettlementPlan([void Function(SettlementPlanBuilder)? updates]) =>
      (SettlementPlanBuilder()..update(updates))._build();

  _$SettlementPlan._({required this.transfers}) : super._();
  @override
  SettlementPlan rebuild(void Function(SettlementPlanBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SettlementPlanBuilder toBuilder() => SettlementPlanBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SettlementPlan && transfers == other.transfers;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, transfers.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SettlementPlan')
          ..add('transfers', transfers))
        .toString();
  }
}

class SettlementPlanBuilder
    implements Builder<SettlementPlan, SettlementPlanBuilder> {
  _$SettlementPlan? _$v;

  ListBuilder<SettlementTransfer>? _transfers;
  ListBuilder<SettlementTransfer> get transfers =>
      _$this._transfers ??= ListBuilder<SettlementTransfer>();
  set transfers(ListBuilder<SettlementTransfer>? transfers) =>
      _$this._transfers = transfers;

  SettlementPlanBuilder() {
    SettlementPlan._defaults(this);
  }

  SettlementPlanBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _transfers = $v.transfers.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SettlementPlan other) {
    _$v = other as _$SettlementPlan;
  }

  @override
  void update(void Function(SettlementPlanBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SettlementPlan build() => _build();

  _$SettlementPlan _build() {
    _$SettlementPlan _$result;
    try {
      _$result = _$v ??
          _$SettlementPlan._(
            transfers: transfers.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'transfers';
        transfers.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SettlementPlan', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
