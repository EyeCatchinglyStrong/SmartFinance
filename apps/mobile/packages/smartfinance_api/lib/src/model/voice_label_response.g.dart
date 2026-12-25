// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_label_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const VoiceLabelResponseOutcomeEnum _$voiceLabelResponseOutcomeEnum_matched =
    const VoiceLabelResponseOutcomeEnum._('matched');
const VoiceLabelResponseOutcomeEnum _$voiceLabelResponseOutcomeEnum_ambiguous =
    const VoiceLabelResponseOutcomeEnum._('ambiguous');
const VoiceLabelResponseOutcomeEnum _$voiceLabelResponseOutcomeEnum_notFound =
    const VoiceLabelResponseOutcomeEnum._('notFound');
const VoiceLabelResponseOutcomeEnum
    _$voiceLabelResponseOutcomeEnum_notUnderstood =
    const VoiceLabelResponseOutcomeEnum._('notUnderstood');

VoiceLabelResponseOutcomeEnum _$voiceLabelResponseOutcomeEnumValueOf(
    String name) {
  switch (name) {
    case 'matched':
      return _$voiceLabelResponseOutcomeEnum_matched;
    case 'ambiguous':
      return _$voiceLabelResponseOutcomeEnum_ambiguous;
    case 'notFound':
      return _$voiceLabelResponseOutcomeEnum_notFound;
    case 'notUnderstood':
      return _$voiceLabelResponseOutcomeEnum_notUnderstood;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VoiceLabelResponseOutcomeEnum>
    _$voiceLabelResponseOutcomeEnumValues = BuiltSet<
        VoiceLabelResponseOutcomeEnum>(const <VoiceLabelResponseOutcomeEnum>[
  _$voiceLabelResponseOutcomeEnum_matched,
  _$voiceLabelResponseOutcomeEnum_ambiguous,
  _$voiceLabelResponseOutcomeEnum_notFound,
  _$voiceLabelResponseOutcomeEnum_notUnderstood,
]);

const VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnum_cache =
    const VoiceLabelResponseLevelEnum._('cache');
const VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnum_llm =
    const VoiceLabelResponseLevelEnum._('llm');
const VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnum_dictionary =
    const VoiceLabelResponseLevelEnum._('dictionary');
const VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnum_retrieval =
    const VoiceLabelResponseLevelEnum._('retrieval');
const VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnum_none =
    const VoiceLabelResponseLevelEnum._('none');

VoiceLabelResponseLevelEnum _$voiceLabelResponseLevelEnumValueOf(String name) {
  switch (name) {
    case 'cache':
      return _$voiceLabelResponseLevelEnum_cache;
    case 'llm':
      return _$voiceLabelResponseLevelEnum_llm;
    case 'dictionary':
      return _$voiceLabelResponseLevelEnum_dictionary;
    case 'retrieval':
      return _$voiceLabelResponseLevelEnum_retrieval;
    case 'none':
      return _$voiceLabelResponseLevelEnum_none;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VoiceLabelResponseLevelEnum>
    _$voiceLabelResponseLevelEnumValues =
    BuiltSet<VoiceLabelResponseLevelEnum>(const <VoiceLabelResponseLevelEnum>[
  _$voiceLabelResponseLevelEnum_cache,
  _$voiceLabelResponseLevelEnum_llm,
  _$voiceLabelResponseLevelEnum_dictionary,
  _$voiceLabelResponseLevelEnum_retrieval,
  _$voiceLabelResponseLevelEnum_none,
]);

Serializer<VoiceLabelResponseOutcomeEnum>
    _$voiceLabelResponseOutcomeEnumSerializer =
    _$VoiceLabelResponseOutcomeEnumSerializer();
Serializer<VoiceLabelResponseLevelEnum>
    _$voiceLabelResponseLevelEnumSerializer =
    _$VoiceLabelResponseLevelEnumSerializer();

class _$VoiceLabelResponseOutcomeEnumSerializer
    implements PrimitiveSerializer<VoiceLabelResponseOutcomeEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'matched': 'matched',
    'ambiguous': 'ambiguous',
    'notFound': 'not_found',
    'notUnderstood': 'not_understood',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'matched': 'matched',
    'ambiguous': 'ambiguous',
    'not_found': 'notFound',
    'not_understood': 'notUnderstood',
  };

  @override
  final Iterable<Type> types = const <Type>[VoiceLabelResponseOutcomeEnum];
  @override
  final String wireName = 'VoiceLabelResponseOutcomeEnum';

  @override
  Object serialize(
          Serializers serializers, VoiceLabelResponseOutcomeEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VoiceLabelResponseOutcomeEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VoiceLabelResponseOutcomeEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VoiceLabelResponseLevelEnumSerializer
    implements PrimitiveSerializer<VoiceLabelResponseLevelEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'cache': 'cache',
    'llm': 'llm',
    'dictionary': 'dictionary',
    'retrieval': 'retrieval',
    'none': 'none',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'cache': 'cache',
    'llm': 'llm',
    'dictionary': 'dictionary',
    'retrieval': 'retrieval',
    'none': 'none',
  };

  @override
  final Iterable<Type> types = const <Type>[VoiceLabelResponseLevelEnum];
  @override
  final String wireName = 'VoiceLabelResponseLevelEnum';

  @override
  Object serialize(Serializers serializers, VoiceLabelResponseLevelEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VoiceLabelResponseLevelEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VoiceLabelResponseLevelEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VoiceLabelResponse extends VoiceLabelResponse {
  @override
  final String transcript;
  @override
  final VoiceLabelResponseOutcomeEnum outcome;
  @override
  final BuiltList<VoiceLabelResponseProposalsInner> proposals;
  @override
  final String? spokenAmountMinor;
  @override
  final String? spokenMerchantText;
  @override
  final VoiceLabelResponseLevelEnum? level;
  @override
  final String? sttModelId;
  @override
  final String? modelId;
  @override
  final String? promptVersion;

  factory _$VoiceLabelResponse(
          [void Function(VoiceLabelResponseBuilder)? updates]) =>
      (VoiceLabelResponseBuilder()..update(updates))._build();

  _$VoiceLabelResponse._(
      {required this.transcript,
      required this.outcome,
      required this.proposals,
      this.spokenAmountMinor,
      this.spokenMerchantText,
      this.level,
      this.sttModelId,
      this.modelId,
      this.promptVersion})
      : super._();
  @override
  VoiceLabelResponse rebuild(
          void Function(VoiceLabelResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VoiceLabelResponseBuilder toBuilder() =>
      VoiceLabelResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VoiceLabelResponse &&
        transcript == other.transcript &&
        outcome == other.outcome &&
        proposals == other.proposals &&
        spokenAmountMinor == other.spokenAmountMinor &&
        spokenMerchantText == other.spokenMerchantText &&
        level == other.level &&
        sttModelId == other.sttModelId &&
        modelId == other.modelId &&
        promptVersion == other.promptVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, transcript.hashCode);
    _$hash = $jc(_$hash, outcome.hashCode);
    _$hash = $jc(_$hash, proposals.hashCode);
    _$hash = $jc(_$hash, spokenAmountMinor.hashCode);
    _$hash = $jc(_$hash, spokenMerchantText.hashCode);
    _$hash = $jc(_$hash, level.hashCode);
    _$hash = $jc(_$hash, sttModelId.hashCode);
    _$hash = $jc(_$hash, modelId.hashCode);
    _$hash = $jc(_$hash, promptVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VoiceLabelResponse')
          ..add('transcript', transcript)
          ..add('outcome', outcome)
          ..add('proposals', proposals)
          ..add('spokenAmountMinor', spokenAmountMinor)
          ..add('spokenMerchantText', spokenMerchantText)
          ..add('level', level)
          ..add('sttModelId', sttModelId)
          ..add('modelId', modelId)
          ..add('promptVersion', promptVersion))
        .toString();
  }
}

class VoiceLabelResponseBuilder
    implements Builder<VoiceLabelResponse, VoiceLabelResponseBuilder> {
  _$VoiceLabelResponse? _$v;

  String? _transcript;
  String? get transcript => _$this._transcript;
  set transcript(String? transcript) => _$this._transcript = transcript;

  VoiceLabelResponseOutcomeEnum? _outcome;
  VoiceLabelResponseOutcomeEnum? get outcome => _$this._outcome;
  set outcome(VoiceLabelResponseOutcomeEnum? outcome) =>
      _$this._outcome = outcome;

  ListBuilder<VoiceLabelResponseProposalsInner>? _proposals;
  ListBuilder<VoiceLabelResponseProposalsInner> get proposals =>
      _$this._proposals ??= ListBuilder<VoiceLabelResponseProposalsInner>();
  set proposals(ListBuilder<VoiceLabelResponseProposalsInner>? proposals) =>
      _$this._proposals = proposals;

  String? _spokenAmountMinor;
  String? get spokenAmountMinor => _$this._spokenAmountMinor;
  set spokenAmountMinor(String? spokenAmountMinor) =>
      _$this._spokenAmountMinor = spokenAmountMinor;

  String? _spokenMerchantText;
  String? get spokenMerchantText => _$this._spokenMerchantText;
  set spokenMerchantText(String? spokenMerchantText) =>
      _$this._spokenMerchantText = spokenMerchantText;

  VoiceLabelResponseLevelEnum? _level;
  VoiceLabelResponseLevelEnum? get level => _$this._level;
  set level(VoiceLabelResponseLevelEnum? level) => _$this._level = level;

  String? _sttModelId;
  String? get sttModelId => _$this._sttModelId;
  set sttModelId(String? sttModelId) => _$this._sttModelId = sttModelId;

  String? _modelId;
  String? get modelId => _$this._modelId;
  set modelId(String? modelId) => _$this._modelId = modelId;

  String? _promptVersion;
  String? get promptVersion => _$this._promptVersion;
  set promptVersion(String? promptVersion) =>
      _$this._promptVersion = promptVersion;

  VoiceLabelResponseBuilder() {
    VoiceLabelResponse._defaults(this);
  }

  VoiceLabelResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _transcript = $v.transcript;
      _outcome = $v.outcome;
      _proposals = $v.proposals.toBuilder();
      _spokenAmountMinor = $v.spokenAmountMinor;
      _spokenMerchantText = $v.spokenMerchantText;
      _level = $v.level;
      _sttModelId = $v.sttModelId;
      _modelId = $v.modelId;
      _promptVersion = $v.promptVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VoiceLabelResponse other) {
    _$v = other as _$VoiceLabelResponse;
  }

  @override
  void update(void Function(VoiceLabelResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VoiceLabelResponse build() => _build();

  _$VoiceLabelResponse _build() {
    _$VoiceLabelResponse _$result;
    try {
      _$result = _$v ??
          _$VoiceLabelResponse._(
            transcript: BuiltValueNullFieldError.checkNotNull(
                transcript, r'VoiceLabelResponse', 'transcript'),
            outcome: BuiltValueNullFieldError.checkNotNull(
                outcome, r'VoiceLabelResponse', 'outcome'),
            proposals: proposals.build(),
            spokenAmountMinor: spokenAmountMinor,
            spokenMerchantText: spokenMerchantText,
            level: level,
            sttModelId: sttModelId,
            modelId: modelId,
            promptVersion: promptVersion,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'proposals';
        proposals.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'VoiceLabelResponse', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
