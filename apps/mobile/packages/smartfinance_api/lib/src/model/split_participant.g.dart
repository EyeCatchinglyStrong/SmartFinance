// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_participant.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SplitParticipant extends SplitParticipant {
  @override
  final String memberId;
  @override
  final String? amountMinor;
  @override
  final int? percentBp;

  factory _$SplitParticipant(
          [void Function(SplitParticipantBuilder)? updates]) =>
      (SplitParticipantBuilder()..update(updates))._build();

  _$SplitParticipant._(
      {required this.memberId, this.amountMinor, this.percentBp})
      : super._();
  @override
  SplitParticipant rebuild(void Function(SplitParticipantBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SplitParticipantBuilder toBuilder() =>
      SplitParticipantBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SplitParticipant &&
        memberId == other.memberId &&
        amountMinor == other.amountMinor &&
        percentBp == other.percentBp;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, memberId.hashCode);
    _$hash = $jc(_$hash, amountMinor.hashCode);
    _$hash = $jc(_$hash, percentBp.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SplitParticipant')
          ..add('memberId', memberId)
          ..add('amountMinor', amountMinor)
          ..add('percentBp', percentBp))
        .toString();
  }
}

class SplitParticipantBuilder
    implements Builder<SplitParticipant, SplitParticipantBuilder> {
  _$SplitParticipant? _$v;

  String? _memberId;
  String? get memberId => _$this._memberId;
  set memberId(String? memberId) => _$this._memberId = memberId;

  String? _amountMinor;
  String? get amountMinor => _$this._amountMinor;
  set amountMinor(String? amountMinor) => _$this._amountMinor = amountMinor;

  int? _percentBp;
  int? get percentBp => _$this._percentBp;
  set percentBp(int? percentBp) => _$this._percentBp = percentBp;

  SplitParticipantBuilder() {
    SplitParticipant._defaults(this);
  }

  SplitParticipantBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _memberId = $v.memberId;
      _amountMinor = $v.amountMinor;
      _percentBp = $v.percentBp;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SplitParticipant other) {
    _$v = other as _$SplitParticipant;
  }

  @override
  void update(void Function(SplitParticipantBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SplitParticipant build() => _build();

  _$SplitParticipant _build() {
    final _$result = _$v ??
        _$SplitParticipant._(
          memberId: BuiltValueNullFieldError.checkNotNull(
              memberId, r'SplitParticipant', 'memberId'),
          amountMinor: amountMinor,
          percentBp: percentBp,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
