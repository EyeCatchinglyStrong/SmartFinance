// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_draft_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CreateDraftRequestSource_Enum _$createDraftRequestSourceEnum_template =
    const CreateDraftRequestSource_Enum._('template');
const CreateDraftRequestSource_Enum _$createDraftRequestSourceEnum_proposal =
    const CreateDraftRequestSource_Enum._('proposal');
const CreateDraftRequestSource_Enum _$createDraftRequestSourceEnum_empty =
    const CreateDraftRequestSource_Enum._('empty');

CreateDraftRequestSource_Enum _$createDraftRequestSourceEnumValueOf(
    String name) {
  switch (name) {
    case 'template':
      return _$createDraftRequestSourceEnum_template;
    case 'proposal':
      return _$createDraftRequestSourceEnum_proposal;
    case 'empty':
      return _$createDraftRequestSourceEnum_empty;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CreateDraftRequestSource_Enum>
    _$createDraftRequestSourceEnumValues = BuiltSet<
        CreateDraftRequestSource_Enum>(const <CreateDraftRequestSource_Enum>[
  _$createDraftRequestSourceEnum_template,
  _$createDraftRequestSourceEnum_proposal,
  _$createDraftRequestSourceEnum_empty,
]);

Serializer<CreateDraftRequestSource_Enum>
    _$createDraftRequestSourceEnumSerializer =
    _$CreateDraftRequestSource_EnumSerializer();

class _$CreateDraftRequestSource_EnumSerializer
    implements PrimitiveSerializer<CreateDraftRequestSource_Enum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'template': 'template',
    'proposal': 'proposal',
    'empty': 'empty',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'template': 'template',
    'proposal': 'proposal',
    'empty': 'empty',
  };

  @override
  final Iterable<Type> types = const <Type>[CreateDraftRequestSource_Enum];
  @override
  final String wireName = 'CreateDraftRequestSource_Enum';

  @override
  Object serialize(
          Serializers serializers, CreateDraftRequestSource_Enum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  CreateDraftRequestSource_Enum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      CreateDraftRequestSource_Enum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$CreateDraftRequest extends CreateDraftRequest {
  @override
  final CreateDraftRequestSource_Enum source_;
  @override
  final String? templateId;
  @override
  final String? proposalId;
  @override
  final String? bankId;

  factory _$CreateDraftRequest(
          [void Function(CreateDraftRequestBuilder)? updates]) =>
      (CreateDraftRequestBuilder()..update(updates))._build();

  _$CreateDraftRequest._(
      {required this.source_, this.templateId, this.proposalId, this.bankId})
      : super._();
  @override
  CreateDraftRequest rebuild(
          void Function(CreateDraftRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  CreateDraftRequestBuilder toBuilder() =>
      CreateDraftRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CreateDraftRequest &&
        source_ == other.source_ &&
        templateId == other.templateId &&
        proposalId == other.proposalId &&
        bankId == other.bankId;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, source_.hashCode);
    _$hash = $jc(_$hash, templateId.hashCode);
    _$hash = $jc(_$hash, proposalId.hashCode);
    _$hash = $jc(_$hash, bankId.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CreateDraftRequest')
          ..add('source_', source_)
          ..add('templateId', templateId)
          ..add('proposalId', proposalId)
          ..add('bankId', bankId))
        .toString();
  }
}

class CreateDraftRequestBuilder
    implements Builder<CreateDraftRequest, CreateDraftRequestBuilder> {
  _$CreateDraftRequest? _$v;

  CreateDraftRequestSource_Enum? _source_;
  CreateDraftRequestSource_Enum? get source_ => _$this._source_;
  set source_(CreateDraftRequestSource_Enum? source_) =>
      _$this._source_ = source_;

  String? _templateId;
  String? get templateId => _$this._templateId;
  set templateId(String? templateId) => _$this._templateId = templateId;

  String? _proposalId;
  String? get proposalId => _$this._proposalId;
  set proposalId(String? proposalId) => _$this._proposalId = proposalId;

  String? _bankId;
  String? get bankId => _$this._bankId;
  set bankId(String? bankId) => _$this._bankId = bankId;

  CreateDraftRequestBuilder() {
    CreateDraftRequest._defaults(this);
  }

  CreateDraftRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _source_ = $v.source_;
      _templateId = $v.templateId;
      _proposalId = $v.proposalId;
      _bankId = $v.bankId;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CreateDraftRequest other) {
    _$v = other as _$CreateDraftRequest;
  }

  @override
  void update(void Function(CreateDraftRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  CreateDraftRequest build() => _build();

  _$CreateDraftRequest _build() {
    final _$result = _$v ??
        _$CreateDraftRequest._(
          source_: BuiltValueNullFieldError.checkNotNull(
              source_, r'CreateDraftRequest', 'source_'),
          templateId: templateId,
          proposalId: proposalId,
          bankId: bankId,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
