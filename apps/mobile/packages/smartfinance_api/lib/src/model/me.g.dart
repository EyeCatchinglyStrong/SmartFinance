// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'me.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const MeRoleEnum _$meRoleEnum_user = const MeRoleEnum._('user');
const MeRoleEnum _$meRoleEnum_admin = const MeRoleEnum._('admin');

MeRoleEnum _$meRoleEnumValueOf(String name) {
  switch (name) {
    case 'user':
      return _$meRoleEnum_user;
    case 'admin':
      return _$meRoleEnum_admin;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<MeRoleEnum> _$meRoleEnumValues =
    BuiltSet<MeRoleEnum>(const <MeRoleEnum>[
  _$meRoleEnum_user,
  _$meRoleEnum_admin,
]);

Serializer<MeRoleEnum> _$meRoleEnumSerializer = _$MeRoleEnumSerializer();

class _$MeRoleEnumSerializer implements PrimitiveSerializer<MeRoleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'user': 'user',
    'admin': 'admin',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'user': 'user',
    'admin': 'admin',
  };

  @override
  final Iterable<Type> types = const <Type>[MeRoleEnum];
  @override
  final String wireName = 'MeRoleEnum';

  @override
  Object serialize(Serializers serializers, MeRoleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  MeRoleEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      MeRoleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$Me extends Me {
  @override
  final String id;
  @override
  final String maskedPhone;
  @override
  final MeRoleEnum role;
  @override
  final int linkedDevices;

  factory _$Me([void Function(MeBuilder)? updates]) =>
      (MeBuilder()..update(updates))._build();

  _$Me._(
      {required this.id,
      required this.maskedPhone,
      required this.role,
      required this.linkedDevices})
      : super._();
  @override
  Me rebuild(void Function(MeBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  MeBuilder toBuilder() => MeBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is Me &&
        id == other.id &&
        maskedPhone == other.maskedPhone &&
        role == other.role &&
        linkedDevices == other.linkedDevices;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, maskedPhone.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, linkedDevices.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'Me')
          ..add('id', id)
          ..add('maskedPhone', maskedPhone)
          ..add('role', role)
          ..add('linkedDevices', linkedDevices))
        .toString();
  }
}

class MeBuilder implements Builder<Me, MeBuilder> {
  _$Me? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _maskedPhone;
  String? get maskedPhone => _$this._maskedPhone;
  set maskedPhone(String? maskedPhone) => _$this._maskedPhone = maskedPhone;

  MeRoleEnum? _role;
  MeRoleEnum? get role => _$this._role;
  set role(MeRoleEnum? role) => _$this._role = role;

  int? _linkedDevices;
  int? get linkedDevices => _$this._linkedDevices;
  set linkedDevices(int? linkedDevices) =>
      _$this._linkedDevices = linkedDevices;

  MeBuilder() {
    Me._defaults(this);
  }

  MeBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _maskedPhone = $v.maskedPhone;
      _role = $v.role;
      _linkedDevices = $v.linkedDevices;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(Me other) {
    _$v = other as _$Me;
  }

  @override
  void update(void Function(MeBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  Me build() => _build();

  _$Me _build() {
    final _$result = _$v ??
        _$Me._(
          id: BuiltValueNullFieldError.checkNotNull(id, r'Me', 'id'),
          maskedPhone: BuiltValueNullFieldError.checkNotNull(
              maskedPhone, r'Me', 'maskedPhone'),
          role: BuiltValueNullFieldError.checkNotNull(role, r'Me', 'role'),
          linkedDevices: BuiltValueNullFieldError.checkNotNull(
              linkedDevices, r'Me', 'linkedDevices'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
