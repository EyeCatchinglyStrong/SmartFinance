//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/skeleton_item.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'skeleton_batch.g.dart';

/// SkeletonBatch
///
/// Properties:
/// * [bundleVersion] 
/// * [skeletons] 
@BuiltValue()
abstract class SkeletonBatch implements Built<SkeletonBatch, SkeletonBatchBuilder> {
  @BuiltValueField(wireName: r'bundle_version')
  int get bundleVersion;

  @BuiltValueField(wireName: r'skeletons')
  BuiltList<SkeletonItem> get skeletons;

  SkeletonBatch._();

  factory SkeletonBatch([void updates(SkeletonBatchBuilder b)]) = _$SkeletonBatch;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SkeletonBatchBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SkeletonBatch> get serializer => _$SkeletonBatchSerializer();
}

class _$SkeletonBatchSerializer implements PrimitiveSerializer<SkeletonBatch> {
  @override
  final Iterable<Type> types = const [SkeletonBatch, _$SkeletonBatch];

  @override
  final String wireName = r'SkeletonBatch';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SkeletonBatch object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'bundle_version';
    yield serializers.serialize(
      object.bundleVersion,
      specifiedType: const FullType(int),
    );
    yield r'skeletons';
    yield serializers.serialize(
      object.skeletons,
      specifiedType: const FullType(BuiltList, [FullType(SkeletonItem)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SkeletonBatch object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SkeletonBatchBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'bundle_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.bundleVersion = valueDes;
          break;
        case r'skeletons':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SkeletonItem)]),
          ) as BuiltList<SkeletonItem>;
          result.skeletons.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SkeletonBatch deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SkeletonBatchBuilder();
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


