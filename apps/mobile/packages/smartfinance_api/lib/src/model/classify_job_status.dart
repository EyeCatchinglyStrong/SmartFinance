//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/prediction_dto.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'classify_job_status.g.dart';

/// ClassifyJobStatus
///
/// Properties:
/// * [jobId] 
/// * [status] 
/// * [predictions] 
@BuiltValue()
abstract class ClassifyJobStatus implements Built<ClassifyJobStatus, ClassifyJobStatusBuilder> {
  @BuiltValueField(wireName: r'job_id')
  String get jobId;

  @BuiltValueField(wireName: r'status')
  ClassifyJobStatusStatusEnum get status;
  // enum statusEnum {  queued,  running,  done,  failed,  };

  @BuiltValueField(wireName: r'predictions')
  BuiltList<PredictionDto> get predictions;

  ClassifyJobStatus._();

  factory ClassifyJobStatus([void updates(ClassifyJobStatusBuilder b)]) = _$ClassifyJobStatus;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ClassifyJobStatusBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ClassifyJobStatus> get serializer => _$ClassifyJobStatusSerializer();
}

class _$ClassifyJobStatusSerializer implements PrimitiveSerializer<ClassifyJobStatus> {
  @override
  final Iterable<Type> types = const [ClassifyJobStatus, _$ClassifyJobStatus];

  @override
  final String wireName = r'ClassifyJobStatus';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ClassifyJobStatus object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'job_id';
    yield serializers.serialize(
      object.jobId,
      specifiedType: const FullType(String),
    );
    yield r'status';
    yield serializers.serialize(
      object.status,
      specifiedType: const FullType(ClassifyJobStatusStatusEnum),
    );
    yield r'predictions';
    yield serializers.serialize(
      object.predictions,
      specifiedType: const FullType(BuiltList, [FullType(PredictionDto)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ClassifyJobStatus object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ClassifyJobStatusBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'job_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.jobId = valueDes;
          break;
        case r'status':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ClassifyJobStatusStatusEnum),
          ) as ClassifyJobStatusStatusEnum;
          result.status = valueDes;
          break;
        case r'predictions':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(PredictionDto)]),
          ) as BuiltList<PredictionDto>;
          result.predictions.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ClassifyJobStatus deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ClassifyJobStatusBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}


class ClassifyJobStatusStatusEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'queued')
  static const ClassifyJobStatusStatusEnum queued = _$classifyJobStatusStatusEnum_queued;
  @BuiltValueEnumConst(wireName: r'running')
  static const ClassifyJobStatusStatusEnum running = _$classifyJobStatusStatusEnum_running;
  @BuiltValueEnumConst(wireName: r'done')
  static const ClassifyJobStatusStatusEnum done = _$classifyJobStatusStatusEnum_done;
  @BuiltValueEnumConst(wireName: r'failed')
  static const ClassifyJobStatusStatusEnum failed = _$classifyJobStatusStatusEnum_failed;

  static Serializer<ClassifyJobStatusStatusEnum> get serializer => _$classifyJobStatusStatusEnumSerializer;

  const ClassifyJobStatusStatusEnum._(String name): super(name);

  static BuiltSet<ClassifyJobStatusStatusEnum> get values => _$classifyJobStatusStatusEnumValues;
  static ClassifyJobStatusStatusEnum valueOf(String name) => _$classifyJobStatusStatusEnumValueOf(name);
}

