// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_candidate.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const VoiceCandidateDirectionEnum _$voiceCandidateDirectionEnum_debit =
    const VoiceCandidateDirectionEnum._('debit');
const VoiceCandidateDirectionEnum _$voiceCandidateDirectionEnum_credit =
    const VoiceCandidateDirectionEnum._('credit');

VoiceCandidateDirectionEnum _$voiceCandidateDirectionEnumValueOf(String name) {
  switch (name) {
    case 'debit':
      return _$voiceCandidateDirectionEnum_debit;
    case 'credit':
      return _$voiceCandidateDirectionEnum_credit;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VoiceCandidateDirectionEnum>
    _$voiceCandidateDirectionEnumValues =
    BuiltSet<VoiceCandidateDirectionEnum>(const <VoiceCandidateDirectionEnum>[
  _$voiceCandidateDirectionEnum_debit,
  _$voiceCandidateDirectionEnum_credit,
]);

const VoiceCandidateLabelSourceEnum _$voiceCandidateLabelSourceEnum_none =
    const VoiceCandidateLabelSourceEnum._('none');
const VoiceCandidateLabelSourceEnum _$voiceCandidateLabelSourceEnum_ai =
    const VoiceCandidateLabelSourceEnum._('ai');
const VoiceCandidateLabelSourceEnum _$voiceCandidateLabelSourceEnum_user =
    const VoiceCandidateLabelSourceEnum._('user');

VoiceCandidateLabelSourceEnum _$voiceCandidateLabelSourceEnumValueOf(
    String name) {
  switch (name) {
    case 'none':
      return _$voiceCandidateLabelSourceEnum_none;
    case 'ai':
      return _$voiceCandidateLabelSourceEnum_ai;
    case 'user':
      return _$voiceCandidateLabelSourceEnum_user;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VoiceCandidateLabelSourceEnum>
    _$voiceCandidateLabelSourceEnumValues = BuiltSet<
        VoiceCandidateLabelSourceEnum>(const <VoiceCandidateLabelSourceEnum>[
  _$voiceCandidateLabelSourceEnum_none,
  _$voiceCandidateLabelSourceEnum_ai,
  _$voiceCandidateLabelSourceEnum_user,
]);

Serializer<VoiceCandidateDirectionEnum>
    _$voiceCandidateDirectionEnumSerializer =
    _$VoiceCandidateDirectionEnumSerializer();
Serializer<VoiceCandidateLabelSourceEnum>
    _$voiceCandidateLabelSourceEnumSerializer =
    _$VoiceCandidateLabelSourceEnumSerializer();

class _$VoiceCandidateDirectionEnumSerializer
    implements PrimitiveSerializer<VoiceCandidateDirectionEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'debit': 'debit',
    'credit': 'credit',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'debit': 'debit',
    'credit': 'credit',
  };

  @override
  final Iterable<Type> types = const <Type>[VoiceCandidateDirectionEnum];
  @override
  final String wireName = 'VoiceCandidateDirectionEnum';

  @override
  Object serialize(Serializers serializers, VoiceCandidateDirectionEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VoiceCandidateDirectionEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VoiceCandidateDirectionEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VoiceCandidateLabelSourceEnumSerializer
    implements PrimitiveSerializer<VoiceCandidateLabelSourceEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'none': 'none',
    'ai': 'ai',
    'user': 'user',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'none': 'none',
    'ai': 'ai',
    'user': 'user',
  };

  @override
  final Iterable<Type> types = const <Type>[VoiceCandidateLabelSourceEnum];
  @override
  final String wireName = 'VoiceCandidateLabelSourceEnum';

  @override
  Object serialize(
          Serializers serializers, VoiceCandidateLabelSourceEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VoiceCandidateLabelSourceEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VoiceCandidateLabelSourceEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VoiceCandidate extends VoiceCandidate {
  @override
  final String rowId;
  @override
  final String amountMinor;
  @override
  final String currency;
  @override
  final VoiceCandidateDirectionEnum? direction;
  @override
  final DateTime occurredAt;
  @override
  final String? merchantDisplay;
  @override
  final String? categoryId;
  @override
  final String? note;
  @override
  final VoiceCandidateLabelSourceEnum labelSource;

  factory _$VoiceCandidate([void Function(VoiceCandidateBuilder)? updates]) =>
      (VoiceCandidateBuilder()..update(updates))._build();

  _$VoiceCandidate._(
      {required this.rowId,
      required this.amountMinor,
      required this.currency,
      this.direction,
      required this.occurredAt,
      this.merchantDisplay,
      this.categoryId,
      this.note,
      required this.labelSource})
      : super._();
  @override
  VoiceCandidate rebuild(void Function(VoiceCandidateBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VoiceCandidateBuilder toBuilder() => VoiceCandidateBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VoiceCandidate &&
        rowId == other.rowId &&
        amountMinor == other.amountMinor &&
        currency == other.currency &&
        direction == other.direction &&
        occurredAt == other.occurredAt &&
        merchantDisplay == other.merchantDisplay &&
        categoryId == other.categoryId &&
        note == other.note &&
        labelSource == other.labelSource;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, rowId.hashCode);
    _$hash = $jc(_$hash, amountMinor.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, direction.hashCode);
    _$hash = $jc(_$hash, occurredAt.hashCode);
    _$hash = $jc(_$hash, merchantDisplay.hashCode);
    _$hash = $jc(_$hash, categoryId.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, labelSource.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VoiceCandidate')
          ..add('rowId', rowId)
          ..add('amountMinor', amountMinor)
          ..add('currency', currency)
          ..add('direction', direction)
          ..add('occurredAt', occurredAt)
          ..add('merchantDisplay', merchantDisplay)
          ..add('categoryId', categoryId)
          ..add('note', note)
          ..add('labelSource', labelSource))
        .toString();
  }
}

class VoiceCandidateBuilder
    implements Builder<VoiceCandidate, VoiceCandidateBuilder> {
  _$VoiceCandidate? _$v;

  String? _rowId;
  String? get rowId => _$this._rowId;
  set rowId(String? rowId) => _$this._rowId = rowId;

  String? _amountMinor;
  String? get amountMinor => _$this._amountMinor;
  set amountMinor(String? amountMinor) => _$this._amountMinor = amountMinor;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  VoiceCandidateDirectionEnum? _direction;
  VoiceCandidateDirectionEnum? get direction => _$this._direction;
  set direction(VoiceCandidateDirectionEnum? direction) =>
      _$this._direction = direction;

  DateTime? _occurredAt;
  DateTime? get occurredAt => _$this._occurredAt;
  set occurredAt(DateTime? occurredAt) => _$this._occurredAt = occurredAt;

  String? _merchantDisplay;
  String? get merchantDisplay => _$this._merchantDisplay;
  set merchantDisplay(String? merchantDisplay) =>
      _$this._merchantDisplay = merchantDisplay;

  String? _categoryId;
  String? get categoryId => _$this._categoryId;
  set categoryId(String? categoryId) => _$this._categoryId = categoryId;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  VoiceCandidateLabelSourceEnum? _labelSource;
  VoiceCandidateLabelSourceEnum? get labelSource => _$this._labelSource;
  set labelSource(VoiceCandidateLabelSourceEnum? labelSource) =>
      _$this._labelSource = labelSource;

  VoiceCandidateBuilder() {
    VoiceCandidate._defaults(this);
  }

  VoiceCandidateBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _rowId = $v.rowId;
      _amountMinor = $v.amountMinor;
      _currency = $v.currency;
      _direction = $v.direction;
      _occurredAt = $v.occurredAt;
      _merchantDisplay = $v.merchantDisplay;
      _categoryId = $v.categoryId;
      _note = $v.note;
      _labelSource = $v.labelSource;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VoiceCandidate other) {
    _$v = other as _$VoiceCandidate;
  }

  @override
  void update(void Function(VoiceCandidateBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VoiceCandidate build() => _build();

  _$VoiceCandidate _build() {
    final _$result = _$v ??
        _$VoiceCandidate._(
          rowId: BuiltValueNullFieldError.checkNotNull(
              rowId, r'VoiceCandidate', 'rowId'),
          amountMinor: BuiltValueNullFieldError.checkNotNull(
              amountMinor, r'VoiceCandidate', 'amountMinor'),
          currency: BuiltValueNullFieldError.checkNotNull(
              currency, r'VoiceCandidate', 'currency'),
          direction: direction,
          occurredAt: BuiltValueNullFieldError.checkNotNull(
              occurredAt, r'VoiceCandidate', 'occurredAt'),
          merchantDisplay: merchantDisplay,
          categoryId: categoryId,
          note: note,
          labelSource: BuiltValueNullFieldError.checkNotNull(
              labelSource, r'VoiceCandidate', 'labelSource'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
