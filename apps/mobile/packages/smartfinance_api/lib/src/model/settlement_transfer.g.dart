// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settlement_transfer.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SettlementTransfer extends SettlementTransfer {
  @override
  final String fromMemberId;
  @override
  final String toMemberId;
  @override
  final String amountMinor;

  factory _$SettlementTransfer(
          [void Function(SettlementTransferBuilder)? updates]) =>
      (SettlementTransferBuilder()..update(updates))._build();

  _$SettlementTransfer._(
      {required this.fromMemberId,
      required this.toMemberId,
      required this.amountMinor})
      : super._();
  @override
  SettlementTransfer rebuild(
          void Function(SettlementTransferBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SettlementTransferBuilder toBuilder() =>
      SettlementTransferBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SettlementTransfer &&
        fromMemberId == other.fromMemberId &&
        toMemberId == other.toMemberId &&
        amountMinor == other.amountMinor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, fromMemberId.hashCode);
    _$hash = $jc(_$hash, toMemberId.hashCode);
    _$hash = $jc(_$hash, amountMinor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SettlementTransfer')
          ..add('fromMemberId', fromMemberId)
          ..add('toMemberId', toMemberId)
          ..add('amountMinor', amountMinor))
        .toString();
  }
}

class SettlementTransferBuilder
    implements Builder<SettlementTransfer, SettlementTransferBuilder> {
  _$SettlementTransfer? _$v;

  String? _fromMemberId;
  String? get fromMemberId => _$this._fromMemberId;
  set fromMemberId(String? fromMemberId) => _$this._fromMemberId = fromMemberId;

  String? _toMemberId;
  String? get toMemberId => _$this._toMemberId;
  set toMemberId(String? toMemberId) => _$this._toMemberId = toMemberId;

  String? _amountMinor;
  String? get amountMinor => _$this._amountMinor;
  set amountMinor(String? amountMinor) => _$this._amountMinor = amountMinor;

  SettlementTransferBuilder() {
    SettlementTransfer._defaults(this);
  }

  SettlementTransferBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _fromMemberId = $v.fromMemberId;
      _toMemberId = $v.toMemberId;
      _amountMinor = $v.amountMinor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SettlementTransfer other) {
    _$v = other as _$SettlementTransfer;
  }

  @override
  void update(void Function(SettlementTransferBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SettlementTransfer build() => _build();

  _$SettlementTransfer _build() {
    final _$result = _$v ??
        _$SettlementTransfer._(
          fromMemberId: BuiltValueNullFieldError.checkNotNull(
              fromMemberId, r'SettlementTransfer', 'fromMemberId'),
          toMemberId: BuiltValueNullFieldError.checkNotNull(
              toMemberId, r'SettlementTransfer', 'toMemberId'),
          amountMinor: BuiltValueNullFieldError.checkNotNull(
              amountMinor, r'SettlementTransfer', 'amountMinor'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
