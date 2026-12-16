// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'check_status.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CheckStatus _$ok = const CheckStatus._('ok');
const CheckStatus _$degraded = const CheckStatus._('degraded');
const CheckStatus _$fail = const CheckStatus._('fail');

CheckStatus _$valueOf(String name) {
  switch (name) {
    case 'ok':
      return _$ok;
    case 'degraded':
      return _$degraded;
    case 'fail':
      return _$fail;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CheckStatus> _$values =
    BuiltSet<CheckStatus>(const <CheckStatus>[
  _$ok,
  _$degraded,
  _$fail,
]);

class _$CheckStatusMeta {
  const _$CheckStatusMeta();
  CheckStatus get ok => _$ok;
  CheckStatus get degraded => _$degraded;
  CheckStatus get fail => _$fail;
  CheckStatus valueOf(String name) => _$valueOf(name);
  BuiltSet<CheckStatus> get values => _$values;
}

abstract class _$CheckStatusMixin {
  // ignore: non_constant_identifier_names
  _$CheckStatusMeta get CheckStatus => const _$CheckStatusMeta();
}

Serializer<CheckStatus> _$checkStatusSerializer = _$CheckStatusSerializer();

class _$CheckStatusSerializer implements PrimitiveSerializer<CheckStatus> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'ok': 'ok',
    'degraded': 'degraded',
    'fail': 'fail',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'ok': 'ok',
    'degraded': 'degraded',
    'fail': 'fail',
  };

  @override
  final Iterable<Type> types = const <Type>[CheckStatus];
  @override
  final String wireName = 'CheckStatus';

  @override
  Object serialize(Serializers serializers, CheckStatus object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CheckStatus deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CheckStatus.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
