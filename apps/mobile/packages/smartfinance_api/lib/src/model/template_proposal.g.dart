// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_proposal.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const TemplateProposalStatusEnum _$templateProposalStatusEnum_open =
    const TemplateProposalStatusEnum._('open');
const TemplateProposalStatusEnum _$templateProposalStatusEnum_drafted =
    const TemplateProposalStatusEnum._('drafted');
const TemplateProposalStatusEnum _$templateProposalStatusEnum_rejected =
    const TemplateProposalStatusEnum._('rejected');

TemplateProposalStatusEnum _$templateProposalStatusEnumValueOf(String name) {
  switch (name) {
    case 'open':
      return _$templateProposalStatusEnum_open;
    case 'drafted':
      return _$templateProposalStatusEnum_drafted;
    case 'rejected':
      return _$templateProposalStatusEnum_rejected;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<TemplateProposalStatusEnum> _$templateProposalStatusEnumValues =
    BuiltSet<TemplateProposalStatusEnum>(const <TemplateProposalStatusEnum>[
  _$templateProposalStatusEnum_open,
  _$templateProposalStatusEnum_drafted,
  _$templateProposalStatusEnum_rejected,
]);

Serializer<TemplateProposalStatusEnum> _$templateProposalStatusEnumSerializer =
    _$TemplateProposalStatusEnumSerializer();

class _$TemplateProposalStatusEnumSerializer
    implements PrimitiveSerializer<TemplateProposalStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'open': 'open',
    'drafted': 'drafted',
    'rejected': 'rejected',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'open': 'open',
    'drafted': 'drafted',
    'rejected': 'rejected',
  };

  @override
  final Iterable<Type> types = const <Type>[TemplateProposalStatusEnum];
  @override
  final String wireName = 'TemplateProposalStatusEnum';

  @override
  Object serialize(Serializers serializers, TemplateProposalStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  TemplateProposalStatusEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      TemplateProposalStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$TemplateProposal extends TemplateProposal {
  @override
  final String id;
  @override
  final String bankId;
  @override
  final String? baseTemplateId;
  @override
  final String? currentPattern;
  @override
  final String proposedPattern;
  @override
  final int clusterDevices;
  @override
  final TemplateProposalStatusEnum status;
  @override
  final TemplateProposalProvenance provenance;
  @override
  final DateTime createdAt;

  factory _$TemplateProposal(
          [void Function(TemplateProposalBuilder)? updates]) =>
      (TemplateProposalBuilder()..update(updates))._build();

  _$TemplateProposal._(
      {required this.id,
      required this.bankId,
      this.baseTemplateId,
      this.currentPattern,
      required this.proposedPattern,
      required this.clusterDevices,
      required this.status,
      required this.provenance,
      required this.createdAt})
      : super._();
  @override
  TemplateProposal rebuild(void Function(TemplateProposalBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  TemplateProposalBuilder toBuilder() =>
      TemplateProposalBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is TemplateProposal &&
        id == other.id &&
        bankId == other.bankId &&
        baseTemplateId == other.baseTemplateId &&
        currentPattern == other.currentPattern &&
        proposedPattern == other.proposedPattern &&
        clusterDevices == other.clusterDevices &&
        status == other.status &&
        provenance == other.provenance &&
        createdAt == other.createdAt;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jc(_$hash, baseTemplateId.hashCode);
    _$hash = $jc(_$hash, currentPattern.hashCode);
    _$hash = $jc(_$hash, proposedPattern.hashCode);
    _$hash = $jc(_$hash, clusterDevices.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, provenance.hashCode);
    _$hash = $jc(_$hash, createdAt.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'TemplateProposal')
          ..add('id', id)
          ..add('bankId', bankId)
          ..add('baseTemplateId', baseTemplateId)
          ..add('currentPattern', currentPattern)
          ..add('proposedPattern', proposedPattern)
          ..add('clusterDevices', clusterDevices)
          ..add('status', status)
          ..add('provenance', provenance)
          ..add('createdAt', createdAt))
        .toString();
  }
}

class TemplateProposalBuilder
    implements Builder<TemplateProposal, TemplateProposalBuilder> {
  _$TemplateProposal? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  String? _baseTemplateId;
  String? get baseTemplateId => _$this._baseTemplateId;
  set baseTemplateId(String? baseTemplateId) =>
      _$this._baseTemplateId = baseTemplateId;

  String? _currentPattern;
  String? get currentPattern => _$this._currentPattern;
  set currentPattern(String? currentPattern) =>
      _$this._currentPattern = currentPattern;

  String? _proposedPattern;
  String? get proposedPattern => _$this._proposedPattern;
  set proposedPattern(String? proposedPattern) =>
      _$this._proposedPattern = proposedPattern;

  int? _clusterDevices;
  int? get clusterDevices => _$this._clusterDevices;
  set clusterDevices(int? clusterDevices) =>
      _$this._clusterDevices = clusterDevices;

  TemplateProposalStatusEnum? _status;
  TemplateProposalStatusEnum? get status => _$this._status;
  set status(TemplateProposalStatusEnum? status) => _$this._status = status;

  TemplateProposalProvenanceBuilder? _provenance;
  TemplateProposalProvenanceBuilder get provenance =>
      _$this._provenance ??= TemplateProposalProvenanceBuilder();
  set provenance(TemplateProposalProvenanceBuilder? provenance) =>
      _$this._provenance = provenance;

  DateTime? _createdAt;
  DateTime? get createdAt => _$this._createdAt;
  set createdAt(DateTime? createdAt) => _$this._createdAt = createdAt;

  TemplateProposalBuilder() {
    TemplateProposal._defaults(this);
  }

  TemplateProposalBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _bankId = $v.bankId;
      _baseTemplateId = $v.baseTemplateId;
      _currentPattern = $v.currentPattern;
      _proposedPattern = $v.proposedPattern;
      _clusterDevices = $v.clusterDevices;
      _status = $v.status;
      _provenance = $v.provenance.toBuilder();
      _createdAt = $v.createdAt;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(TemplateProposal other) {
    _$v = other as _$TemplateProposal;
  }

  @override
  void update(void Function(TemplateProposalBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  TemplateProposal build() => _build();

  _$TemplateProposal _build() {
    _$TemplateProposal _$result;
    try {
      _$result = _$v ??
          _$TemplateProposal._(
            id: BuiltValueNullFieldError.checkNotNull(
                id, r'TemplateProposal', 'id'),
            bankId: BuiltValueNullFieldError.checkNotNull(
                bankId, r'TemplateProposal', 'bankId'),
            baseTemplateId: baseTemplateId,
            currentPattern: currentPattern,
            proposedPattern: BuiltValueNullFieldError.checkNotNull(
                proposedPattern, r'TemplateProposal', 'proposedPattern'),
            clusterDevices: BuiltValueNullFieldError.checkNotNull(
                clusterDevices, r'TemplateProposal', 'clusterDevices'),
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'TemplateProposal', 'status'),
            provenance: provenance.build(),
            createdAt: BuiltValueNullFieldError.checkNotNull(
                createdAt, r'TemplateProposal', 'createdAt'),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'provenance';
        provenance.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'TemplateProposal', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
