//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/date.dart';
import 'package:smartfinance_api/src/model/parse_stats_batch_counts_inner.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'parse_stats_batch.g.dart';

/// ParseStatsBatch
///
/// Properties:
/// * [day] 
/// * [bundleVersion] 
/// * [counts] 
@BuiltValue()
abstract class ParseStatsBatch implements Built<ParseStatsBatch, ParseStatsBatchBuilder> {
  @BuiltValueField(wireName: r'day')
  Date get day;

  @BuiltValueField(wireName: r'bundle_version')
  int get bundleVersion;

  @BuiltValueField(wireName: r'counts')
  BuiltList<ParseStatsBatchCountsInner> get counts;

  ParseStatsBatch._();

  factory ParseStatsBatch([void updates(ParseStatsBatchBuilder b)]) = _$ParseStatsBatch;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ParseStatsBatchBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<ParseStatsBatch> get serializer => _$ParseStatsBatchSerializer();
}

class _$ParseStatsBatchSerializer implements PrimitiveSerializer<ParseStatsBatch> {
  @override
  final Iterable<Type> types = const [ParseStatsBatch, _$ParseStatsBatch];

  @override
  final String wireName = r'ParseStatsBatch';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ParseStatsBatch object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'day';
    yield serializers.serialize(
      object.day,
      specifiedType: const FullType(Date),
    );
    yield r'bundle_version';
    yield serializers.serialize(
      object.bundleVersion,
      specifiedType: const FullType(int),
    );
    yield r'counts';
    yield serializers.serialize(
      object.counts,
      specifiedType: const FullType(BuiltList, [FullType(ParseStatsBatchCountsInner)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    ParseStatsBatch object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ParseStatsBatchBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'day':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(Date),
          ) as Date;
          result.day = valueDes;
          break;
        case r'bundle_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.bundleVersion = valueDes;
          break;
        case r'counts':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(ParseStatsBatchCountsInner)]),
          ) as BuiltList<ParseStatsBatchCountsInner>;
          result.counts.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ParseStatsBatch deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ParseStatsBatchBuilder();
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


