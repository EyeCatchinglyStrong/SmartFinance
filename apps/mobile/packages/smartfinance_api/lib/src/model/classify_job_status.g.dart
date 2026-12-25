// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classify_job_status.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ClassifyJobStatusStatusEnum _$classifyJobStatusStatusEnum_queued =
    const ClassifyJobStatusStatusEnum._('queued');
const ClassifyJobStatusStatusEnum _$classifyJobStatusStatusEnum_running =
    const ClassifyJobStatusStatusEnum._('running');
const ClassifyJobStatusStatusEnum _$classifyJobStatusStatusEnum_done =
    const ClassifyJobStatusStatusEnum._('done');
const ClassifyJobStatusStatusEnum _$classifyJobStatusStatusEnum_failed =
    const ClassifyJobStatusStatusEnum._('failed');

ClassifyJobStatusStatusEnum _$classifyJobStatusStatusEnumValueOf(String name) {
  switch (name) {
    case 'queued':
      return _$classifyJobStatusStatusEnum_queued;
    case 'running':
      return _$classifyJobStatusStatusEnum_running;
    case 'done':
      return _$classifyJobStatusStatusEnum_done;
    case 'failed':
      return _$classifyJobStatusStatusEnum_failed;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ClassifyJobStatusStatusEnum>
    _$classifyJobStatusStatusEnumValues =
    BuiltSet<ClassifyJobStatusStatusEnum>(const <ClassifyJobStatusStatusEnum>[
  _$classifyJobStatusStatusEnum_queued,
  _$classifyJobStatusStatusEnum_running,
  _$classifyJobStatusStatusEnum_done,
  _$classifyJobStatusStatusEnum_failed,
]);

Serializer<ClassifyJobStatusStatusEnum>
    _$classifyJobStatusStatusEnumSerializer =
    _$ClassifyJobStatusStatusEnumSerializer();

class _$ClassifyJobStatusStatusEnumSerializer
    implements PrimitiveSerializer<ClassifyJobStatusStatusEnum> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'queued': 'queued',
    'running': 'running',
    'done': 'done',
    'failed': 'failed',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'queued': 'queued',
    'running': 'running',
    'done': 'done',
    'failed': 'failed',
  };

  @override
  final Iterable<Type> types = const <Type>[ClassifyJobStatusStatusEnum];
  @override
  final String wireName = 'ClassifyJobStatusStatusEnum';

  @override
  Object serialize(Serializers serializers, ClassifyJobStatusStatusEnum object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ClassifyJobStatusStatusEnum deserialize(
          Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ClassifyJobStatusStatusEnum.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

class _$ClassifyJobStatus extends ClassifyJobStatus {
  @override
  final String jobId;
  @override
  final ClassifyJobStatusStatusEnum status;
  @override
  final BuiltList<PredictionDto> predictions;

  factory _$ClassifyJobStatus(
          [void Function(ClassifyJobStatusBuilder)? updates]) =>
      (ClassifyJobStatusBuilder()..update(updates))._build();

  _$ClassifyJobStatus._(
      {required this.jobId, required this.status, required this.predictions})
      : super._();
  @override
  ClassifyJobStatus rebuild(void Function(ClassifyJobStatusBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ClassifyJobStatusBuilder toBuilder() =>
      ClassifyJobStatusBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ClassifyJobStatus &&
        jobId == other.jobId &&
        status == other.status &&
        predictions == other.predictions;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, jobId.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, predictions.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ClassifyJobStatus')
          ..add('jobId', jobId)
          ..add('status', status)
          ..add('predictions', predictions))
        .toString();
  }
}

class ClassifyJobStatusBuilder
    implements Builder<ClassifyJobStatus, ClassifyJobStatusBuilder> {
  _$ClassifyJobStatus? _$v;

  String? _jobId;
  String? get jobId => _$this._jobId;
  set jobId(String? jobId) => _$this._jobId = jobId;

  ClassifyJobStatusStatusEnum? _status;
  ClassifyJobStatusStatusEnum? get status => _$this._status;
  set status(ClassifyJobStatusStatusEnum? status) => _$this._status = status;

  ListBuilder<PredictionDto>? _predictions;
  ListBuilder<PredictionDto> get predictions =>
      _$this._predictions ??= ListBuilder<PredictionDto>();
  set predictions(ListBuilder<PredictionDto>? predictions) =>
      _$this._predictions = predictions;

  ClassifyJobStatusBuilder() {
    ClassifyJobStatus._defaults(this);
  }

  ClassifyJobStatusBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _jobId = $v.jobId;
      _status = $v.status;
      _predictions = $v.predictions.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ClassifyJobStatus other) {
    _$v = other as _$ClassifyJobStatus;
  }

  @override
  void update(void Function(ClassifyJobStatusBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ClassifyJobStatus build() => _build();

  _$ClassifyJobStatus _build() {
    _$ClassifyJobStatus _$result;
    try {
      _$result = _$v ??
          _$ClassifyJobStatus._(
            jobId: BuiltValueNullFieldError.checkNotNull(
                jobId, r'ClassifyJobStatus', 'jobId'),
            status: BuiltValueNullFieldError.checkNotNull(
                status, r'ClassifyJobStatus', 'status'),
            predictions: predictions.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'predictions';
        predictions.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
            r'ClassifyJobStatus', _$failedField, e.toString());
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
