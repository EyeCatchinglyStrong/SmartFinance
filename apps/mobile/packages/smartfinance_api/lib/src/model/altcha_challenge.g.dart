// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'altcha_challenge.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const AltchaChallengeAlgorithmEnum _$altchaChallengeAlgorithmEnum_SHA_256 =
    const AltchaChallengeAlgorithmEnum._('SHA_256');

AltchaChallengeAlgorithmEnum _$altchaChallengeAlgorithmEnumValueOf(
    String name) {
  switch (name) {
    case 'SHA_256':
      return _$altchaChallengeAlgorithmEnum_SHA_256;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<AltchaChallengeAlgorithmEnum>
    _$altchaChallengeAlgorithmEnumValues =
    BuiltSet<AltchaChallengeAlgorithmEnum>(const <AltchaChallengeAlgorithmEnum>[
  _$altchaChallengeAlgorithmEnum_SHA_256,
]);

Serializer<AltchaChallengeAlgorithmEnum>
    _$altchaChallengeAlgorithmEnumSerializer =
    _$AltchaChallengeAlgorithmEnumSerializer();

class _$AltchaChallengeAlgorithmEnumSerializer
    implements PrimitiveSerializer<AltchaChallengeAlgorithmEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'SHA_256': 'SHA-256',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'SHA-256': 'SHA_256',
  };

  @override
  final Iterable<Type> types = const <Type>[AltchaChallengeAlgorithmEnum];
  @override
  final String wireName = 'AltchaChallengeAlgorithmEnum';

  @override
  Object serialize(Serializers serializers, AltchaChallengeAlgorithmEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  AltchaChallengeAlgorithmEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      AltchaChallengeAlgorithmEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$AltchaChallenge extends AltchaChallenge {
  @override
  final AltchaChallengeAlgorithmEnum algorithm;
  @override
  final String challenge;
  @override
  final int maxnumber;
  @override
  final String salt;
  @override
  final String signature;

  factory _$AltchaChallenge([void Function(AltchaChallengeBuilder)? updates]) =>
      (AltchaChallengeBuilder()..update(updates))._build();

  _$AltchaChallenge._(
      {required this.algorithm,
      required this.challenge,
      required this.maxnumber,
      required this.salt,
      required this.signature})
      : super._();
  @override
  AltchaChallenge rebuild(void Function(AltchaChallengeBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AltchaChallengeBuilder toBuilder() => AltchaChallengeBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AltchaChallenge &&
        algorithm == other.algorithm &&
        challenge == other.challenge &&
        maxnumber == other.maxnumber &&
        salt == other.salt &&
        signature == other.signature;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, algorithm.hashCode);
    _$hash = $jc(_$hash, challenge.hashCode);
    _$hash = $jc(_$hash, maxnumber.hashCode);
    _$hash = $jc(_$hash, salt.hashCode);
    _$hash = $jc(_$hash, signature.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AltchaChallenge')
          ..add('algorithm', algorithm)
          ..add('challenge', challenge)
          ..add('maxnumber', maxnumber)
          ..add('salt', salt)
          ..add('signature', signature))
        .toString();
  }
}

class AltchaChallengeBuilder
    implements Builder<AltchaChallenge, AltchaChallengeBuilder> {
  _$AltchaChallenge? _$v;

  AltchaChallengeAlgorithmEnum? _algorithm;
  AltchaChallengeAlgorithmEnum? get algorithm => _$this._algorithm;
  set algorithm(AltchaChallengeAlgorithmEnum? algorithm) =>
      _$this._algorithm = algorithm;

  String? _challenge;
  String? get challenge => _$this._challenge;
  set challenge(String? challenge) => _$this._challenge = challenge;

  int? _maxnumber;
  int? get maxnumber => _$this._maxnumber;
  set maxnumber(int? maxnumber) => _$this._maxnumber = maxnumber;

  String? _salt;
  String? get salt => _$this._salt;
  set salt(String? salt) => _$this._salt = salt;

  String? _signature;
  String? get signature => _$this._signature;
  set signature(String? signature) => _$this._signature = signature;

  AltchaChallengeBuilder() {
    AltchaChallenge._defaults(this);
  }

  AltchaChallengeBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _algorithm = $v.algorithm;
      _challenge = $v.challenge;
      _maxnumber = $v.maxnumber;
      _salt = $v.salt;
      _signature = $v.signature;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AltchaChallenge other) {
    _$v = other as _$AltchaChallenge;
  }

  @override
  void update(void Function(AltchaChallengeBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AltchaChallenge build() => _build();

  _$AltchaChallenge _build() {
    final _$result = _$v ??
        _$AltchaChallenge._(
          algorithm: BuiltValueNullFieldError.checkNotNull(
              algorithm, r'AltchaChallenge', 'algorithm'),
          challenge: BuiltValueNullFieldError.checkNotNull(
              challenge, r'AltchaChallenge', 'challenge'),
          maxnumber: BuiltValueNullFieldError.checkNotNull(
              maxnumber, r'AltchaChallenge', 'maxnumber'),
          salt: BuiltValueNullFieldError.checkNotNull(
              salt, r'AltchaChallenge', 'salt'),
          signature: BuiltValueNullFieldError.checkNotNull(
              signature, r'AltchaChallenge', 'signature'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
