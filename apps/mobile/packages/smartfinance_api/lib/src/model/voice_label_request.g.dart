// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_label_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const VoiceLabelRequestLocaleEnum _$voiceLabelRequestLocaleEnum_fa =
    const VoiceLabelRequestLocaleEnum._('fa');
const VoiceLabelRequestLocaleEnum _$voiceLabelRequestLocaleEnum_en =
    const VoiceLabelRequestLocaleEnum._('en');

VoiceLabelRequestLocaleEnum _$voiceLabelRequestLocaleEnumValueOf(String name) {
  switch (name) {
    case 'fa':
      return _$voiceLabelRequestLocaleEnum_fa;
    case 'en':
      return _$voiceLabelRequestLocaleEnum_en;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<VoiceLabelRequestLocaleEnum>
    _$voiceLabelRequestLocaleEnumValues =
    BuiltSet<VoiceLabelRequestLocaleEnum>(const <VoiceLabelRequestLocaleEnum>[
  _$voiceLabelRequestLocaleEnum_fa,
  _$voiceLabelRequestLocaleEnum_en,
]);

Serializer<VoiceLabelRequestLocaleEnum>
    _$voiceLabelRequestLocaleEnumSerializer =
    _$VoiceLabelRequestLocaleEnumSerializer();

class _$VoiceLabelRequestLocaleEnumSerializer
    implements PrimitiveSerializer<VoiceLabelRequestLocaleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'fa': 'fa',
    'en': 'en',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'fa': 'fa',
    'en': 'en',
  };

  @override
  final Iterable<Type> types = const <Type>[VoiceLabelRequestLocaleEnum];
  @override
  final String wireName = 'VoiceLabelRequestLocaleEnum';

  @override
  Object serialize(Serializers serializers, VoiceLabelRequestLocaleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  VoiceLabelRequestLocaleEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      VoiceLabelRequestLocaleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$VoiceLabelRequest extends VoiceLabelRequest {
  @override
  final String? transcript;
  @override
  final VoiceLabelRequestLocaleEnum? locale;
  @override
  final BuiltList<VoiceCandidate> candidates;
  @override
  final int taxonomyVersion;
  @override
  final DateTime? now;

  factory _$VoiceLabelRequest(
          [void Function(VoiceLabelRequestBuilder)? updates]) =>
      (VoiceLabelRequestBuilder()..update(updates))._build();

  _$VoiceLabelRequest._(
      {this.transcript,
      this.locale,
      required this.candidates,
      required this.taxonomyVersion,
      this.now})
      : super._();
  @override
  VoiceLabelRequest rebuild(void Function(VoiceLabelRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  VoiceLabelRequestBuilder toBuilder() =>
      VoiceLabelRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is VoiceLabelRequest &&
        transcript == other.transcript &&
        locale == other.locale &&
        candidates == other.candidates &&
        taxonomyVersion == other.taxonomyVersion &&
        now == other.now;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, transcript.hashCode);
    _$hash = $jc(_$hash, locale.hashCode);
    _$hash = $jc(_$hash, candidates.hashCode);
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jc(_$hash, now.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'VoiceLabelRequest')
          ..add('transcript', transcript)
          ..add('locale', locale)
          ..add('candidates', candidates)
          ..add('taxonomyVersion', taxonomyVersion)
          ..add('now', now))
        .toString();
  }
}

class VoiceLabelRequestBuilder
    implements Builder<VoiceLabelRequest, VoiceLabelRequestBuilder> {
  _$VoiceLabelRequest? _$v;

  String? _transcript;
  String? get transcript => _$this._transcript;
  set transcript(String? transcript) => _$this._transcript = transcript;

  VoiceLabelRequestLocaleEnum? _locale;
  VoiceLabelRequestLocaleEnum? get locale => _$this._locale;
  set locale(VoiceLabelRequestLocaleEnum? locale) => _$this._locale = locale;

  ListBuilder<VoiceCandidate>? _candidates;
  ListBuilder<VoiceCandidate> get candidates =>
      _$this._candidates ??= ListBuilder<VoiceCandidate>();
  set candidates(ListBuilder<VoiceCandidate>? candidates) =>
      _$this._candidates = candidates;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  DateTime? _now;
  DateTime? get now => _$this._now;
  set now(DateTime? now) => _$this._now = now;

  VoiceLabelRequestBuilder() {
    VoiceLabelRequest._defaults(this);
  }

  VoiceLabelRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _transcript = $v.transcript;
      _locale = $v.locale;
      _candidates = $v.candidates.toBuilder();
      _taxonomyVersion = $v.taxonomyVersion;
      _now = $v.now;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(VoiceLabelRequest other) {
    _$v = other as _$VoiceLabelRequest;
  }

  @override
  void update(void Function(VoiceLabelRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  VoiceLabelRequest build() => _build();

  _$VoiceLabelRequest _build() {
    _$VoiceLabelRequest _$result;
    try {
      _$result = _$v ??
          _$VoiceLabelRequest._(
            transcript: transcript,
            locale: locale,
            candidates: candidates.build(),
            taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
                taxonomyVersion, r'VoiceLabelRequest', 'taxonomyVersion'),
            now: now,
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'candidates';
        candidates.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'VoiceLabelRequest', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
