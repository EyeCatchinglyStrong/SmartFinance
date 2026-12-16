//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'otp_channel.g.dart';

class OtpChannel extends EnumClass {

  @BuiltValueEnumConst(wireName: r'sms')
  static const OtpChannel sms = _$sms;
  @BuiltValueEnumConst(wireName: r'bale')
  static const OtpChannel bale = _$bale;

  static Serializer<OtpChannel> get serializer => _$otpChannelSerializer;

  const OtpChannel._(String name): super(name);

  static BuiltSet<OtpChannel> get values => _$values;
  static OtpChannel valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class OtpChannelMixin = Object with _$OtpChannelMixin;

