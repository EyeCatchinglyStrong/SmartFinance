// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_space_expense_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CreateSpaceExpenseRequestSplitTypeEnum
    _$createSpaceExpenseRequestSplitTypeEnum_equal =
    const CreateSpaceExpenseRequestSplitTypeEnum._('equal');
const CreateSpaceExpenseRequestSplitTypeEnum
    _$createSpaceExpenseRequestSplitTypeEnum_exact =
    const CreateSpaceExpenseRequestSplitTypeEnum._('exact');
const CreateSpaceExpenseRequestSplitTypeEnum
    _$createSpaceExpenseRequestSplitTypeEnum_percent =
    const CreateSpaceExpenseRequestSplitTypeEnum._('percent');

CreateSpaceExpenseRequestSplitTypeEnum
    _$createSpaceExpenseRequestSplitTypeEnumValueOf(String name) {
  switch (name) {
    case 'equal':
      return _$createSpaceExpenseRequestSplitTypeEnum_equal;
    case 'exact':
      return _$createSpaceExpenseRequestSplitTypeEnum_exact;
    case 'percent':
      return _$createSpaceExpenseRequestSplitTypeEnum_percent;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CreateSpaceExpenseRequestSplitTypeEnum>
    _$createSpaceExpenseRequestSplitTypeEnumValues = BuiltSet<
        CreateSpaceExpenseRequestSplitTypeEnum>(const <CreateSpaceExpenseRequestSplitTypeEnum>[
  _$createSpaceExpenseRequestSplitTypeEnum_equal,
  _$createSpaceExpenseRequestSplitTypeEnum_exact,
  _$createSpaceExpenseRequestSplitTypeEnum_percent,
]);

Serializer<CreateSpaceExpenseRequestSplitTypeEnum>
    _$createSpaceExpenseRequestSplitTypeEnumSerializer =
    _$CreateSpaceExpenseRequestSplitTypeEnumSerializer();

class _$CreateSpaceExpenseRequestSplitTypeEnumSerializer
    implements PrimitiveSerializer<CreateSpaceExpenseRequestSplitTypeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'equal': 'equal',
    'exact': 'exact',
    'percent': 'percent',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'equal': 'equal',
    'exact': 'exact',
    'percent': 'percent',
  };

  @override
  final Iterable<Type> types = const <Type>[
    CreateSpaceExpenseRequestSplitTypeEnum
  ];
  @override
  final String wireName = 'CreateSpaceExpenseRequestSplitTypeEnum';

  @override
  Object serialize(Serializers serializers,
          CreateSpaceExpenseRequestSplitTypeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CreateSpaceExpenseRequestSplitTypeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CreateSpaceExpenseRequestSplitTypeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CreateSpaceExpenseRequest extends CreateSpaceExpenseRequest {
  @override
  final String description;
  @override
  final Money total;
  @override
  final String paidByMemberId;
  @override
  final DateTime occurredAt;
  @override
  final CreateSpaceExpenseRequestSplitTypeEnum splitType;
  @override
  final BuiltList<SplitParticipant> participants;

  factory _$CreateSpaceExpenseRequest(
          [void Function(CreateSpaceExpenseRequestBuilder)? updates]) =>
      (CreateSpaceExpenseRequestBuilder()..update(updates))._build();

  _$CreateSpaceExpenseRequest._(
      {required this.description,
      required this.total,
      required this.paidByMemberId,
      required this.occurredAt,
      required this.splitType,
      required this.participants})
      : super._();
  @override
  CreateSpaceExpenseRequest rebuild(
          void Function(CreateSpaceExpenseRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CreateSpaceExpenseRequestBuilder toBuilder() =>
      CreateSpaceExpenseRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateSpaceExpenseRequest &&
        description == other.description &&
        total == other.total &&
        paidByMemberId == other.paidByMemberId &&
        occurredAt == other.occurredAt &&
        splitType == other.splitType &&
        participants == other.participants;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, description.hashCode);
    _$hash = $jc(_$hash, total.hashCode);
    _$hash = $jc(_$hash, paidByMemberId.hashCode);
    _$hash = $jc(_$hash, occurredAt.hashCode);
    _$hash = $jc(_$hash, splitType.hashCode);
    _$hash = $jc(_$hash, participants.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateSpaceExpenseRequest')
          ..add('description', description)
          ..add('total', total)
          ..add('paidByMemberId', paidByMemberId)
          ..add('occurredAt', occurredAt)
          ..add('splitType', splitType)
          ..add('participants', participants))
        .toString();
  }
}

class CreateSpaceExpenseRequestBuilder
    implements
        Builder<CreateSpaceExpenseRequest, CreateSpaceExpenseRequestBuilder> {
  _$CreateSpaceExpenseRequest? _$v;

  String? _description;
  String? get description => _$this._description;
  set description(String? description) => _$this._description = description;

  MoneyBuilder? _total;
  MoneyBuilder get total => _$this._total ??= MoneyBuilder();
  set total(MoneyBuilder? total) => _$this._total = total;

  String? _paidByMemberId;
  String? get paidByMemberId => _$this._paidByMemberId;
  set paidByMemberId(String? paidByMemberId) =>
      _$this._paidByMemberId = paidByMemberId;

  DateTime? _occurredAt;
  DateTime? get occurredAt => _$this._occurredAt;
  set occurredAt(DateTime? occurredAt) => _$this._occurredAt = occurredAt;

  CreateSpaceExpenseRequestSplitTypeEnum? _splitType;
  CreateSpaceExpenseRequestSplitTypeEnum? get splitType => _$this._splitType;
  set splitType(CreateSpaceExpenseRequestSplitTypeEnum? splitType) =>
      _$this._splitType = splitType;

  ListBuilder<SplitParticipant>? _participants;
  ListBuilder<SplitParticipant> get participants =>
      _$this._participants ??= ListBuilder<SplitParticipant>();
  set participants(ListBuilder<SplitParticipant>? participants) =>
      _$this._participants = participants;

  CreateSpaceExpenseRequestBuilder() {
    CreateSpaceExpenseRequest._defaults(this);
  }

  CreateSpaceExpenseRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _description = $v.description;
      _total = $v.total.toBuilder();
      _paidByMemberId = $v.paidByMemberId;
      _occurredAt = $v.occurredAt;
      _splitType = $v.splitType;
      _participants = $v.participants.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateSpaceExpenseRequest other) {
    _$v = other as _$CreateSpaceExpenseRequest;
  }

  @override
  void update(void Function(CreateSpaceExpenseRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateSpaceExpenseRequest build() => _build();

  _$CreateSpaceExpenseRequest _build() {
    _$CreateSpaceExpenseRequest _$result;
    try {
      _$result = _$v ??
          _$CreateSpaceExpenseRequest._(
            description: BuiltValueNullFieldError.checkNotNull(
                description, r'CreateSpaceExpenseRequest', 'description'),
            total: total.build(),
            paidByMemberId: BuiltValueNullFieldError.checkNotNull(
                paidByMemberId, r'CreateSpaceExpenseRequest', 'paidByMemberId'),
            occurredAt: BuiltValueNullFieldError.checkNotNull(
                occurredAt, r'CreateSpaceExpenseRequest', 'occurredAt'),
            splitType: BuiltValueNullFieldError.checkNotNull(
                splitType, r'CreateSpaceExpenseRequest', 'splitType'),
            participants: participants.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'total';
        total.build();

        _$failedField = 'participants';
        participants.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'CreateSpaceExpenseRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
