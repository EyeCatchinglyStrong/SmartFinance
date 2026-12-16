// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'interpret_request.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const InterpretRequestLocaleEnum _$interpretRequestLocaleEnum_fa =
    const InterpretRequestLocaleEnum._('fa');
const InterpretRequestLocaleEnum _$interpretRequestLocaleEnum_en =
    const InterpretRequestLocaleEnum._('en');

InterpretRequestLocaleEnum _$interpretRequestLocaleEnumValueOf(String name) {
  switch (name) {
    case 'fa':
      return _$interpretRequestLocaleEnum_fa;
    case 'en':
      return _$interpretRequestLocaleEnum_en;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<InterpretRequestLocaleEnum> _$interpretRequestLocaleEnumValues =
    BuiltSet<InterpretRequestLocaleEnum>(const <InterpretRequestLocaleEnum>[
  _$interpretRequestLocaleEnum_fa,
  _$interpretRequestLocaleEnum_en,
]);

Serializer<InterpretRequestLocaleEnum> _$interpretRequestLocaleEnumSerializer =
    _$InterpretRequestLocaleEnumSerializer();

class _$InterpretRequestLocaleEnumSerializer
    implements PrimitiveSerializer<InterpretRequestLocaleEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'fa': 'fa',
    'en': 'en',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'fa': 'fa',
    'en': 'en',
  };

  @override
  final Iterable<Type> types = const <Type>[InterpretRequestLocaleEnum];
  @override
  final String wireName = 'InterpretRequestLocaleEnum';

  @override
  Object serialize(Serializers serializers, InterpretRequestLocaleEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  InterpretRequestLocaleEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      InterpretRequestLocaleEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$InterpretRequest extends InterpretRequest {
  @override
  final String query;
  @override
  final InterpretRequestLocaleEnum locale;
  @override
  final String todayJalali;
  @override
  final int taxonomyVersion;

  factory _$InterpretRequest(
          [void Function(InterpretRequestBuilder)? updates]) =>
      (InterpretRequestBuilder()..update(updates))._build();

  _$InterpretRequest._(
      {required this.query,
      required this.locale,
      required this.todayJalali,
      required this.taxonomyVersion})
      : super._();
  @override
  InterpretRequest rebuild(void Function(InterpretRequestBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  InterpretRequestBuilder toBuilder() =>
      InterpretRequestBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is InterpretRequest &&
        query == other.query &&
        locale == other.locale &&
        todayJalali == other.todayJalali &&
        taxonomyVersion == other.taxonomyVersion;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, query.hashCode);
    _$hash = $jc(_$hash, locale.hashCode);
    _$hash = $jc(_$hash, todayJalali.hashCode);
    _$hash = $jc(_$hash, taxonomyVersion.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'InterpretRequest')
          ..add('query', query)
          ..add('locale', locale)
          ..add('todayJalali', todayJalali)
          ..add('taxonomyVersion', taxonomyVersion))
        .toString();
  }
}

class InterpretRequestBuilder
    implements Builder<InterpretRequest, InterpretRequestBuilder> {
  _$InterpretRequest? _$v;

  String? _query;
  String? get query => _$this._query;
  set query(String? query) => _$this._query = query;

  InterpretRequestLocaleEnum? _locale;
  InterpretRequestLocaleEnum? get locale => _$this._locale;
  set locale(InterpretRequestLocaleEnum? locale) => _$this._locale = locale;

  String? _todayJalali;
  String? get todayJalali => _$this._todayJalali;
  set todayJalali(String? todayJalali) => _$this._todayJalali = todayJalali;

  int? _taxonomyVersion;
  int? get taxonomyVersion => _$this._taxonomyVersion;
  set taxonomyVersion(int? taxonomyVersion) =>
      _$this._taxonomyVersion = taxonomyVersion;

  InterpretRequestBuilder() {
    InterpretRequest._defaults(this);
  }

  InterpretRequestBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _query = $v.query;
      _locale = $v.locale;
      _todayJalali = $v.todayJalali;
      _taxonomyVersion = $v.taxonomyVersion;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(InterpretRequest other) {
    _$v = other as _$InterpretRequest;
  }

  @override
  void update(void Function(InterpretRequestBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  InterpretRequest build() => _build();

  _$InterpretRequest _build() {
    final _$result = _$v ??
        _$InterpretRequest._(
          query: BuiltValueNullFieldError.checkNotNull(
              query, r'InterpretRequest', 'query'),
          locale: BuiltValueNullFieldError.checkNotNull(
              locale, r'InterpretRequest', 'locale'),
          todayJalali: BuiltValueNullFieldError.checkNotNull(
              todayJalali, r'InterpretRequest', 'todayJalali'),
          taxonomyVersion: BuiltValueNullFieldError.checkNotNull(
              taxonomyVersion, r'InterpretRequest', 'taxonomyVersion'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
