// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'submit_skeletons202_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SubmitSkeletons202Response extends SubmitSkeletons202Response {
  @override
  final int accepted;
  @override
  final int rejectedPii;
  @override
  final int duplicates;

  factory _$SubmitSkeletons202Response(
          [void Function(SubmitSkeletons202ResponseBuilder)? updates]) =>
      (SubmitSkeletons202ResponseBuilder()..update(updates))._build();

  _$SubmitSkeletons202Response._(
      {required this.accepted,
      required this.rejectedPii,
      required this.duplicates})
      : super._();
  @override
  SubmitSkeletons202Response rebuild(
          void Function(SubmitSkeletons202ResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SubmitSkeletons202ResponseBuilder toBuilder() =>
      SubmitSkeletons202ResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SubmitSkeletons202Response &&
        accepted == other.accepted &&
        rejectedPii == other.rejectedPii &&
        duplicates == other.duplicates;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, accepted.hashCode);
    _$hash = $jc(_$hash, rejectedPii.hashCode);
    _$hash = $jc(_$hash, duplicates.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SubmitSkeletons202Response')
          ..add('accepted', accepted)
          ..add('rejectedPii', rejectedPii)
          ..add('duplicates', duplicates))
        .toString();
  }
}

class SubmitSkeletons202ResponseBuilder
    implements
        Builder<SubmitSkeletons202Response, SubmitSkeletons202ResponseBuilder> {
  _$SubmitSkeletons202Response? _$v;

  int? _accepted;
  int? get accepted => _$this._accepted;
  set accepted(int? accepted) => _$this._accepted = accepted;

  int? _rejectedPii;
  int? get rejectedPii => _$this._rejectedPii;
  set rejectedPii(int? rejectedPii) => _$this._rejectedPii = rejectedPii;

  int? _duplicates;
  int? get duplicates => _$this._duplicates;
  set duplicates(int? duplicates) => _$this._duplicates = duplicates;

  SubmitSkeletons202ResponseBuilder() {
    SubmitSkeletons202Response._defaults(this);
  }

  SubmitSkeletons202ResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _accepted = $v.accepted;
      _rejectedPii = $v.rejectedPii;
      _duplicates = $v.duplicates;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SubmitSkeletons202Response other) {
    _$v = other as _$SubmitSkeletons202Response;
  }

  @override
  void update(void Function(SubmitSkeletons202ResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SubmitSkeletons202Response build() => _build();

  _$SubmitSkeletons202Response _build() {
    final _$result = _$v ??
        _$SubmitSkeletons202Response._(
          accepted: BuiltValueNullFieldError.checkNotNull(
              accepted, r'SubmitSkeletons202Response', 'accepted'),
          rejectedPii: BuiltValueNullFieldError.checkNotNull(
              rejectedPii, r'SubmitSkeletons202Response', 'rejectedPii'),
          duplicates: BuiltValueNullFieldError.checkNotNull(
              duplicates, r'SubmitSkeletons202Response', 'duplicates'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
