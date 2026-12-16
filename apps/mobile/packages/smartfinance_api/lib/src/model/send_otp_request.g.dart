// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_otp_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$SendOtpRequest extends SendOtpRequest {
  @override
  final String phone;
  @override
  final OtpChannel channel;
  @override
  final String captcha;

  factory _$SendOtpRequest([void Function(SendOtpRequestBuilder)? updates]) =>
      (SendOtpRequestBuilder()..update(updates))._build();

  _$SendOtpRequest._(
      {required this.phone, required this.channel, required this.captcha})
      : super._();
  @override
  SendOtpRequest rebuild(void Function(SendOtpRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SendOtpRequestBuilder toBuilder() => SendOtpRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SendOtpRequest &&
        phone == other.phone &&
        channel == other.channel &&
        captcha == other.captcha;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, phone.hashCode);
    _$hash = $jc(_$hash, channel.hashCode);
    _$hash = $jc(_$hash, captcha.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SendOtpRequest')
          ..add('phone', phone)
          ..add('channel', channel)
          ..add('captcha', captcha))
        .toString();
  }
}

class SendOtpRequestBuilder
    implements Builder<SendOtpRequest, SendOtpRequestBuilder> {
  _$SendOtpRequest? _$v;

  String? _phone;
  String? get phone => _$this._phone;
  set phone(String? phone) => _$this._phone = phone;

  OtpChannel? _channel;
  OtpChannel? get channel => _$this._channel;
  set channel(OtpChannel? channel) => _$this._channel = channel;

  String? _captcha;
  String? get captcha => _$this._captcha;
  set captcha(String? captcha) => _$this._captcha = captcha;

  SendOtpRequestBuilder() {
    SendOtpRequest._defaults(this);
  }

  SendOtpRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _phone = $v.phone;
      _channel = $v.channel;
      _captcha = $v.captcha;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SendOtpRequest other) {
    _$v = other as _$SendOtpRequest;
  }

  @override
  void update(void Function(SendOtpRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SendOtpRequest build() => _build();

  _$SendOtpRequest _build() {
    final _$result = _$v ??
        _$SendOtpRequest._(
          phone: BuiltValueNullFieldError.checkNotNull(
              phone, r'SendOtpRequest', 'phone'),
          channel: BuiltValueNullFieldError.checkNotNull(
              channel, r'SendOtpRequest', 'channel'),
          captcha: BuiltValueNullFieldError.checkNotNull(
              captcha, r'SendOtpRequest', 'captcha'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
