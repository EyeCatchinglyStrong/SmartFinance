// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'otp_problem.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$OtpProblem extends OtpProblem {
  @override
  final int? remainingAttempts;
  @override
  final String type;
  @override
  final String title;
  @override
  final int status;
  @override
  final String? detail;
  @override
  final String instance;
  @override
  final String requestId;
  @override
  final BuiltList<InvalidParam>? invalidParams;

  factory _$OtpProblem([void Function(OtpProblemBuilder)? updates]) =>
      (OtpProblemBuilder()..update(updates))._build();

  _$OtpProblem._(
      {this.remainingAttempts,
      required this.type,
      required this.title,
      required this.status,
      this.detail,
      required this.instance,
      required this.requestId,
      this.invalidParams})
      : super._();
  @override
  OtpProblem rebuild(void Function(OtpProblemBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  OtpProblemBuilder toBuilder() => OtpProblemBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is OtpProblem &&
        remainingAttempts == other.remainingAttempts &&
        type == other.type &&
        title == other.title &&
        status == other.status &&
        detail == other.detail &&
        instance == other.instance &&
        requestId == other.requestId &&
        invalidParams == other.invalidParams;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, remainingAttempts.hashCode);
    _$hash = $jc(_$hash, type.hashCode);
    _$hash = $jc(_$hash, title.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, detail.hashCode);
    _$hash = $jc(_$hash, instance.hashCode);
    _$hash = $jc(_$hash, requestId.hashCode);
    _$hash = $jc(_$hash, invalidParams.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'OtpProblem')
          ..add('remainingAttempts', remainingAttempts)
          ..add('type', type)
          ..add('title', title)
          ..add('status', status)
          ..add('detail', detail)
          ..add('instance', instance)
          ..add('requestId', requestId)
          ..add('invalidParams', invalidParams))
        .toString();
  }
}

class OtpProblemBuilder
    implements Builder<OtpProblem, OtpProblemBuilder>, ProblemBuilder {
  _$OtpProblem? _$v;

  int? _remainingAttempts;
  int? get remainingAttempts => _$this._remainingAttempts;
  set remainingAttempts(covariant int? remainingAttempts) =>
      _$this._remainingAttempts = remainingAttempts;

  String? _type;
  String? get type => _$this._type;
  set type(covariant String? type) => _$this._type = type;

  String? _title;
  String? get title => _$this._title;
  set title(covariant String? title) => _$this._title = title;

  int? _status;
  int? get status => _$this._status;
  set status(covariant int? status) => _$this._status = status;

  String? _detail;
  String? get detail => _$this._detail;
  set detail(covariant String? detail) => _$this._detail = detail;

  String? _instance;
  String? get instance => _$this._instance;
  set instance(covariant String? instance) => _$this._instance = instance;

  String? _requestId;
  String? get requestId => _$this._requestId;
  set requestId(covariant String? requestId) => _$this._requestId = requestId;

  ListBuilder<InvalidParam>? _invalidParams;
  ListBuilder<InvalidParam> get invalidParams =>
      _$this._invalidParams ??= ListBuilder<InvalidParam>();
  set invalidParams(covariant ListBuilder<InvalidParam>? invalidParams) =>
      _$this._invalidParams = invalidParams;

  OtpProblemBuilder() {
    OtpProblem._defaults(this);
  }

  OtpProblemBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _remainingAttempts = $v.remainingAttempts;
      _type = $v.type;
      _title = $v.title;
      _status = $v.status;
      _detail = $v.detail;
      _instance = $v.instance;
      _requestId = $v.requestId;
      _invalidParams = $v.invalidParams?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(covariant OtpProblem other) {
    _$v = other as _$OtpProblem;
  }

  @override
  void update(void Function(OtpProblemBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  OtpProblem build() => _build();

  _$OtpProblem _build() {
    _$OtpProblem _$result;
    try {
      _$result = _$v ??
          _$OtpProblem._(
            remainingAttempts: remainingAttempts,
            type: BuiltValueNullFieldError.checkNotNull(
                type, r'OtpProblem', 'type'),
            title: BuiltValueNullFieldError.checkNotNull(
                title, r'OtpProblem', 'title'),
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'OtpProblem', 'status'),
            detail: detail,
            instance: BuiltValueNullFieldError.checkNotNull(
                instance, r'OtpProblem', 'instance'),
            requestId: BuiltValueNullFieldError.checkNotNull(
                requestId, r'OtpProblem', 'requestId'),
            invalidParams: _invalidParams?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'invalidParams';
        _invalidParams?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'OtpProblem', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
