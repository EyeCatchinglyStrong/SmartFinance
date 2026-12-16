// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_member.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SpaceMemberRoleEnum _$spaceMemberRoleEnum_owner =
    const SpaceMemberRoleEnum._('owner');
const SpaceMemberRoleEnum _$spaceMemberRoleEnum_member =
    const SpaceMemberRoleEnum._('member');

SpaceMemberRoleEnum _$spaceMemberRoleEnumValueOf(String name) {
  switch (name) {
    case 'owner':
      return _$spaceMemberRoleEnum_owner;
    case 'member':
      return _$spaceMemberRoleEnum_member;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SpaceMemberRoleEnum> _$spaceMemberRoleEnumValues =
    BuiltSet<SpaceMemberRoleEnum>(const <SpaceMemberRoleEnum>[
  _$spaceMemberRoleEnum_owner,
  _$spaceMemberRoleEnum_member,
]);

const SpaceMemberKindEnum _$spaceMemberKindEnum_user =
    const SpaceMemberKindEnum._('user');
const SpaceMemberKindEnum _$spaceMemberKindEnum_placeholder =
    const SpaceMemberKindEnum._('placeholder');
const SpaceMemberKindEnum _$spaceMemberKindEnum_deleted =
    const SpaceMemberKindEnum._('deleted');

SpaceMemberKindEnum _$spaceMemberKindEnumValueOf(String name) {
  switch (name) {
    case 'user':
      return _$spaceMemberKindEnum_user;
    case 'placeholder':
      return _$spaceMemberKindEnum_placeholder;
    case 'deleted':
      return _$spaceMemberKindEnum_deleted;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SpaceMemberKindEnum> _$spaceMemberKindEnumValues =
    BuiltSet<SpaceMemberKindEnum>(const <SpaceMemberKindEnum>[
  _$spaceMemberKindEnum_user,
  _$spaceMemberKindEnum_placeholder,
  _$spaceMemberKindEnum_deleted,
]);

Serializer<SpaceMemberRoleEnum> _$spaceMemberRoleEnumSerializer =
    _$SpaceMemberRoleEnumSerializer();
Serializer<SpaceMemberKindEnum> _$spaceMemberKindEnumSerializer =
    _$SpaceMemberKindEnumSerializer();

class _$SpaceMemberRoleEnumSerializer
    implements PrimitiveSerializer<SpaceMemberRoleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'owner': 'owner',
    'member': 'member',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'owner': 'owner',
    'member': 'member',
  };

  @override
  final Iterable<Type> types = const <Type>[SpaceMemberRoleEnum];
  @override
  final String wireName = 'SpaceMemberRoleEnum';

  @override
  Object serialize(Serializers serializers, SpaceMemberRoleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SpaceMemberRoleEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SpaceMemberRoleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SpaceMemberKindEnumSerializer
    implements PrimitiveSerializer<SpaceMemberKindEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'user': 'user',
    'placeholder': 'placeholder',
    'deleted': 'deleted',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'user': 'user',
    'placeholder': 'placeholder',
    'deleted': 'deleted',
  };

  @override
  final Iterable<Type> types = const <Type>[SpaceMemberKindEnum];
  @override
  final String wireName = 'SpaceMemberKindEnum';

  @override
  Object serialize(Serializers serializers, SpaceMemberKindEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SpaceMemberKindEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SpaceMemberKindEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SpaceMember extends SpaceMember {
  @override
  final String id;
  @override
  final String nickname;
  @override
  final SpaceMemberRoleEnum role;
  @override
  final SpaceMemberKindEnum kind;
  @override
  final String balanceMinor;

  factory _$SpaceMember([void Function(SpaceMemberBuilder)? updates]) =>
      (SpaceMemberBuilder()..update(updates))._build();

  _$SpaceMember._(
      {required this.id,
      required this.nickname,
      required this.role,
      required this.kind,
      required this.balanceMinor})
      : super._();
  @override
  SpaceMember rebuild(void Function(SpaceMemberBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceMemberBuilder toBuilder() => SpaceMemberBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceMember &&
        id == other.id &&
        nickname == other.nickname &&
        role == other.role &&
        kind == other.kind &&
        balanceMinor == other.balanceMinor;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, nickname.hashCode);
    _$hash = $jc(_$hash, role.hashCode);
    _$hash = $jc(_$hash, kind.hashCode);
    _$hash = $jc(_$hash, balanceMinor.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceMember')
          ..add('id', id)
          ..add('nickname', nickname)
          ..add('role', role)
          ..add('kind', kind)
          ..add('balanceMinor', balanceMinor))
        .toString();
  }
}

class SpaceMemberBuilder implements Builder<SpaceMember, SpaceMemberBuilder> {
  _$SpaceMember? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _nickname;
  String? get nickname => _$this._nickname;
  set nickname(String? nickname) => _$this._nickname = nickname;

  SpaceMemberRoleEnum? _role;
  SpaceMemberRoleEnum? get role => _$this._role;
  set role(SpaceMemberRoleEnum? role) => _$this._role = role;

  SpaceMemberKindEnum? _kind;
  SpaceMemberKindEnum? get kind => _$this._kind;
  set kind(SpaceMemberKindEnum? kind) => _$this._kind = kind;

  String? _balanceMinor;
  String? get balanceMinor => _$this._balanceMinor;
  set balanceMinor(String? balanceMinor) => _$this._balanceMinor = balanceMinor;

  SpaceMemberBuilder() {
    SpaceMember._defaults(this);
  }

  SpaceMemberBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _nickname = $v.nickname;
      _role = $v.role;
      _kind = $v.kind;
      _balanceMinor = $v.balanceMinor;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceMember other) {
    _$v = other as _$SpaceMember;
  }

  @override
  void update(void Function(SpaceMemberBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceMember build() => _build();

  _$SpaceMember _build() {
    final _$result = _$v ??
        _$SpaceMember._(
          id: BuiltValueNullFieldError.checkNotNull(id, r'SpaceMember', 'id'),
          nickname: BuiltValueNullFieldError.checkNotNull(
              nickname, r'SpaceMember', 'nickname'),
          role: BuiltValueNullFieldError.checkNotNull(
              role, r'SpaceMember', 'role'),
          kind: BuiltValueNullFieldError.checkNotNull(
              kind, r'SpaceMember', 'kind'),
          balanceMinor: BuiltValueNullFieldError.checkNotNull(
              balanceMinor, r'SpaceMember', 'balanceMinor'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
