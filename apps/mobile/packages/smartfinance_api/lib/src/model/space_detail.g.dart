// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'space_detail.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const SpaceDetailMyRoleEnum _$spaceDetailMyRoleEnum_owner =
    const SpaceDetailMyRoleEnum._('owner');
const SpaceDetailMyRoleEnum _$spaceDetailMyRoleEnum_member =
    const SpaceDetailMyRoleEnum._('member');

SpaceDetailMyRoleEnum _$spaceDetailMyRoleEnumValueOf(String name) {
  switch (name) {
    case 'owner':
      return _$spaceDetailMyRoleEnum_owner;
    case 'member':
      return _$spaceDetailMyRoleEnum_member;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<SpaceDetailMyRoleEnum> _$spaceDetailMyRoleEnumValues =
    BuiltSet<SpaceDetailMyRoleEnum>(const <SpaceDetailMyRoleEnum>[
  _$spaceDetailMyRoleEnum_owner,
  _$spaceDetailMyRoleEnum_member,
]);

Serializer<SpaceDetailMyRoleEnum> _$spaceDetailMyRoleEnumSerializer =
    _$SpaceDetailMyRoleEnumSerializer();

class _$SpaceDetailMyRoleEnumSerializer
    implements PrimitiveSerializer<SpaceDetailMyRoleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'owner': 'owner',
    'member': 'member',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'owner': 'owner',
    'member': 'member',
  };

  @override
  final Iterable<Type> types = const <Type>[SpaceDetailMyRoleEnum];
  @override
  final String wireName = 'SpaceDetailMyRoleEnum';

  @override
  Object serialize(Serializers serializers, SpaceDetailMyRoleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  SpaceDetailMyRoleEnum deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      SpaceDetailMyRoleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$SpaceDetail extends SpaceDetail {
  @override
  final String id;
  @override
  final String name;
  @override
  final String myMemberId;
  @override
  final SpaceDetailMyRoleEnum myRole;
  @override
  final String? inviteCode;
  @override
  final DateTime? inviteExpiresAt;
  @override
  final String currency;
  @override
  final String totalSpentMinor;
  @override
  final BuiltList<SpaceMember> members;
  @override
  final BuiltList<Settlement>? pendingSettlements;
  @override
  final SpaceExpensePage expenses;

  factory _$SpaceDetail([void Function(SpaceDetailBuilder)? updates]) =>
      (SpaceDetailBuilder()..update(updates))._build();

  _$SpaceDetail._(
      {required this.id,
      required this.name,
      required this.myMemberId,
      required this.myRole,
      this.inviteCode,
      this.inviteExpiresAt,
      required this.currency,
      required this.totalSpentMinor,
      required this.members,
      this.pendingSettlements,
      required this.expenses})
      : super._();
  @override
  SpaceDetail rebuild(void Function(SpaceDetailBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  SpaceDetailBuilder toBuilder() => SpaceDetailBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is SpaceDetail &&
        id == other.id &&
        name == other.name &&
        myMemberId == other.myMemberId &&
        myRole == other.myRole &&
        inviteCode == other.inviteCode &&
        inviteExpiresAt == other.inviteExpiresAt &&
        currency == other.currency &&
        totalSpentMinor == other.totalSpentMinor &&
        members == other.members &&
        pendingSettlements == other.pendingSettlements &&
        expenses == other.expenses;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, myMemberId.hashCode);
    _$hash = $jc(_$hash, myRole.hashCode);
    _$hash = $jc(_$hash, inviteCode.hashCode);
    _$hash = $jc(_$hash, inviteExpiresAt.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, totalSpentMinor.hashCode);
    _$hash = $jc(_$hash, members.hashCode);
    _$hash = $jc(_$hash, pendingSettlements.hashCode);
    _$hash = $jc(_$hash, expenses.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'SpaceDetail')
          ..add('id', id)
          ..add('name', name)
          ..add('myMemberId', myMemberId)
          ..add('myRole', myRole)
          ..add('inviteCode', inviteCode)
          ..add('inviteExpiresAt', inviteExpiresAt)
          ..add('currency', currency)
          ..add('totalSpentMinor', totalSpentMinor)
          ..add('members', members)
          ..add('pendingSettlements', pendingSettlements)
          ..add('expenses', expenses))
        .toString();
  }
}

class SpaceDetailBuilder implements Builder<SpaceDetail, SpaceDetailBuilder> {
  _$SpaceDetail? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  String? _myMemberId;
  String? get myMemberId => _$this._myMemberId;
  set myMemberId(String? myMemberId) => _$this._myMemberId = myMemberId;

  SpaceDetailMyRoleEnum? _myRole;
  SpaceDetailMyRoleEnum? get myRole => _$this._myRole;
  set myRole(SpaceDetailMyRoleEnum? myRole) => _$this._myRole = myRole;

  String? _inviteCode;
  String? get inviteCode => _$this._inviteCode;
  set inviteCode(String? inviteCode) => _$this._inviteCode = inviteCode;

  DateTime? _inviteExpiresAt;
  DateTime? get inviteExpiresAt => _$this._inviteExpiresAt;
  set inviteExpiresAt(DateTime? inviteExpiresAt) =>
      _$this._inviteExpiresAt = inviteExpiresAt;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  String? _totalSpentMinor;
  String? get totalSpentMinor => _$this._totalSpentMinor;
  set totalSpentMinor(String? totalSpentMinor) =>
      _$this._totalSpentMinor = totalSpentMinor;

  ListBuilder<SpaceMember>? _members;
  ListBuilder<SpaceMember> get members =>
      _$this._members ??= ListBuilder<SpaceMember>();
  set members(ListBuilder<SpaceMember>? members) => _$this._members = members;

  ListBuilder<Settlement>? _pendingSettlements;
  ListBuilder<Settlement> get pendingSettlements =>
      _$this._pendingSettlements ??= ListBuilder<Settlement>();
  set pendingSettlements(ListBuilder<Settlement>? pendingSettlements) =>
      _$this._pendingSettlements = pendingSettlements;

  SpaceExpensePageBuilder? _expenses;
  SpaceExpensePageBuilder get expenses =>
      _$this._expenses ??= SpaceExpensePageBuilder();
  set expenses(SpaceExpensePageBuilder? expenses) =>
      _$this._expenses = expenses;

  SpaceDetailBuilder() {
    SpaceDetail._defaults(this);
  }

  SpaceDetailBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _name = $v.name;
      _myMemberId = $v.myMemberId;
      _myRole = $v.myRole;
      _inviteCode = $v.inviteCode;
      _inviteExpiresAt = $v.inviteExpiresAt;
      _currency = $v.currency;
      _totalSpentMinor = $v.totalSpentMinor;
      _members = $v.members.toBuilder();
      _pendingSettlements = $v.pendingSettlements?.toBuilder();
      _expenses = $v.expenses.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(SpaceDetail other) {
    _$v = other as _$SpaceDetail;
  }

  @override
  void update(void Function(SpaceDetailBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  SpaceDetail build() => _build();

  _$SpaceDetail _build() {
    _$SpaceDetail _$result;
    try {
      _$result = _$v ??
          _$SpaceDetail._(
            id: BuiltValueNullFieldError.checkNotNull(id, r'SpaceDetail', 'id'),
            name: BuiltValueNullFieldError.checkNotNull(
                name, r'SpaceDetail', 'name'),
            myMemberId: BuiltValueNullFieldError.checkNotNull(
                myMemberId, r'SpaceDetail', 'myMemberId'),
            myRole: BuiltValueNullFieldError.checkNotNull(
                myRole, r'SpaceDetail', 'myRole'),
            inviteCode: inviteCode,
            inviteExpiresAt: inviteExpiresAt,
            currency: BuiltValueNullFieldError.checkNotNull(
                currency, r'SpaceDetail', 'currency'),
            totalSpentMinor: BuiltValueNullFieldError.checkNotNull(
                totalSpentMinor, r'SpaceDetail', 'totalSpentMinor'),
            members: members.build(),
            pendingSettlements: _pendingSettlements?.build(),
            expenses: expenses.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'members';
        members.build();
        _$failedField = 'pendingSettlements';
        _pendingSettlements?.build();
        _$failedField = 'expenses';
        expenses.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'SpaceDetail', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
