// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'otp_channel.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const OtpChannel _$sms = const OtpChannel._('sms');
const OtpChannel _$bale = const OtpChannel._('bale');

OtpChannel _$valueOf(String name) {
  switch (name) {
    case 'sms':
      return _$sms;
    case 'bale':
      return _$bale;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<OtpChannel> _$values = BuiltSet<OtpChannel>(const <OtpChannel>[
  _$sms,
  _$bale,
]);

class _$OtpChannelMeta {
  const _$OtpChannelMeta();
  OtpChannel get sms => _$sms;
  OtpChannel get bale => _$bale;
  OtpChannel valueOf(String name) => _$valueOf(name);
  BuiltSet<OtpChannel> get values => _$values;
}

abstract class _$OtpChannelMixin {
  // ignore: non_constant_identifier_names
  _$OtpChannelMeta get OtpChannel => const _$OtpChannelMeta();
}

Serializer<OtpChannel> _$otpChannelSerializer = _$OtpChannelSerializer();

class _$OtpChannelSerializer implements PrimitiveSerializer<OtpChannel> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'sms': 'sms',
    'bale': 'bale',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'sms': 'sms',
    'bale': 'bale',
  };

  @override
  final Iterable<Type> types = const <Type>[OtpChannel];
  @override
  final String wireName = 'OtpChannel';

  @override
  Object serialize(Serializers serializers, OtpChannel object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  OtpChannel deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      OtpChannel.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
