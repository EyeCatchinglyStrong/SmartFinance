// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'readiness.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ReadinessStatusEnum _$readinessStatusEnum_ready =
    const ReadinessStatusEnum._('ready');
const ReadinessStatusEnum _$readinessStatusEnum_degraded =
    const ReadinessStatusEnum._('degraded');
const ReadinessStatusEnum _$readinessStatusEnum_notReady =
    const ReadinessStatusEnum._('notReady');

ReadinessStatusEnum _$readinessStatusEnumValueOf(String name) {
  switch (name) {
    case 'ready':
      return _$readinessStatusEnum_ready;
    case 'degraded':
      return _$readinessStatusEnum_degraded;
    case 'notReady':
      return _$readinessStatusEnum_notReady;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ReadinessStatusEnum> _$readinessStatusEnumValues =
    BuiltSet<ReadinessStatusEnum>(const <ReadinessStatusEnum>[
  _$readinessStatusEnum_ready,
  _$readinessStatusEnum_degraded,
  _$readinessStatusEnum_notReady,
]);

Serializer<ReadinessStatusEnum> _$readinessStatusEnumSerializer =
    _$ReadinessStatusEnumSerializer();

class _$ReadinessStatusEnumSerializer
    implements PrimitiveSerializer<ReadinessStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'ready': 'ready',
    'degraded': 'degraded',
    'notReady': 'not_ready',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'ready': 'ready',
    'degraded': 'degraded',
    'not_ready': 'notReady',
  };

  @override
  final Iterable<Type> types = const <Type>[ReadinessStatusEnum];
  @override
  final String wireName = 'ReadinessStatusEnum';

  @override
  Object serialize(Serializers serializers, ReadinessStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ReadinessStatusEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ReadinessStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$Readiness extends Readiness {
  @override
  final ReadinessStatusEnum status;
  @override
  final ReadinessChecks checks;

  factory _$Readiness([void Function(ReadinessBuilder)? updates]) =>
      (ReadinessBuilder()..update(updates))._build();

  _$Readiness._({required this.status, required this.checks}) : super._();
  @override
  Readiness rebuild(void Function(ReadinessBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ReadinessBuilder toBuilder() => ReadinessBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Readiness &&
        status == other.status &&
        checks == other.checks;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, checks.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Readiness')
          ..add('status', status)
          ..add('checks', checks))
        .toString();
  }
}

class ReadinessBuilder implements Builder<Readiness, ReadinessBuilder> {
  _$Readiness? _$v;

  ReadinessStatusEnum? _status;
  ReadinessStatusEnum? get status => _$this._status;
  set status(ReadinessStatusEnum? status) => _$this._status = status;

  ReadinessChecksBuilder? _checks;
  ReadinessChecksBuilder get checks =>
      _$this._checks ??= ReadinessChecksBuilder();
  set checks(ReadinessChecksBuilder? checks) => _$this._checks = checks;

  ReadinessBuilder() {
    Readiness._defaults(this);
  }

  ReadinessBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _status = $v.status;
      _checks = $v.checks.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Readiness other) {
    _$v = other as _$Readiness;
  }

  @override
  void update(void Function(ReadinessBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Readiness build() => _build();

  _$Readiness _build() {
    _$Readiness _$result;
    try {
      _$result = _$v ??
          _$Readiness._(
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'Readiness', 'status'),
            checks: checks.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'checks';
        checks.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'Readiness', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
