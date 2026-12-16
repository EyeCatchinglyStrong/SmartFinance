// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_otp_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SendOtpResponse extends SendOtpResponse {
  @override
  final int expiresIn;
  @override
  final int resendAfter;
  @override
  final OtpChannel channel;

  factory _$SendOtpResponse([void Function(SendOtpResponseBuilder)? updates]) =>
      (SendOtpResponseBuilder()..update(updates))._build();

  _$SendOtpResponse._(
      {required this.expiresIn,
      required this.resendAfter,
      required this.channel})
      : super._();
  @override
  SendOtpResponse rebuild(void Function(SendOtpResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SendOtpResponseBuilder toBuilder() => SendOtpResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SendOtpResponse &&
        expiresIn == other.expiresIn &&
        resendAfter == other.resendAfter &&
        channel == other.channel;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, expiresIn.hashCode);
    _$hash = $jc(_$hash, resendAfter.hashCode);
    _$hash = $jc(_$hash, channel.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SendOtpResponse')
          ..add('expiresIn', expiresIn)
          ..add('resendAfter', resendAfter)
          ..add('channel', channel))
        .toString();
  }
}

class SendOtpResponseBuilder
    implements Builder<SendOtpResponse, SendOtpResponseBuilder> {
  _$SendOtpResponse? _$v;

  int? _expiresIn;
  int? get expiresIn => _$this._expiresIn;
  set expiresIn(int? expiresIn) => _$this._expiresIn = expiresIn;

  int? _resendAfter;
  int? get resendAfter => _$this._resendAfter;
  set resendAfter(int? resendAfter) => _$this._resendAfter = resendAfter;

  OtpChannel? _channel;
  OtpChannel? get channel => _$this._channel;
  set channel(OtpChannel? channel) => _$this._channel = channel;

  SendOtpResponseBuilder() {
    SendOtpResponse._defaults(this);
  }

  SendOtpResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _expiresIn = $v.expiresIn;
      _resendAfter = $v.resendAfter;
      _channel = $v.channel;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SendOtpResponse other) {
    _$v = other as _$SendOtpResponse;
  }

  @override
  void update(void Function(SendOtpResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SendOtpResponse build() => _build();

  _$SendOtpResponse _build() {
    final _$result = _$v ??
        _$SendOtpResponse._(
          expiresIn: BuiltValueNullFieldError.checkNotNull(
              expiresIn, r'SendOtpResponse', 'expiresIn'),
          resendAfter: BuiltValueNullFieldError.checkNotNull(
              resendAfter, r'SendOtpResponse', 'resendAfter'),
          channel: BuiltValueNullFieldError.checkNotNull(
              channel, r'SendOtpResponse', 'channel'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
