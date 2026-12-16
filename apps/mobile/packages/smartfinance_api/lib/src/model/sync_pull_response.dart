//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/sync_pulled_record.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'sync_pull_response.g.dart';

/// SyncPullResponse
///
/// Properties:
/// * [records] 
/// * [nextCursor] 
/// * [hasMore] 
@BuiltValue()
abstract class SyncPullResponse implements Built<SyncPullResponse, SyncPullResponseBuilder> {
  @BuiltValueField(wireName: r'records')
  BuiltList<SyncPulledRecord> get records;

  @BuiltValueField(wireName: r'next_cursor')
  String get nextCursor;

  @BuiltValueField(wireName: r'has_more')
  bool get hasMore;

  SyncPullResponse._();

  factory SyncPullResponse([void updates(SyncPullResponseBuilder b)]) = _$SyncPullResponse;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SyncPullResponseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SyncPullResponse> get serializer => _$SyncPullResponseSerializer();
}

class _$SyncPullResponseSerializer implements PrimitiveSerializer<SyncPullResponse> {
  @override
  final Iterable<Type> types = const [SyncPullResponse, _$SyncPullResponse];

  @override
  final String wireName = r'SyncPullResponse';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SyncPullResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'records';
    yield serializers.serialize(
      object.records,
      specifiedType: const FullType(BuiltList, [FullType(SyncPulledRecord)]),
    );
    yield r'next_cursor';
    yield serializers.serialize(
      object.nextCursor,
      specifiedType: const FullType(String),
    );
    yield r'has_more';
    yield serializers.serialize(
      object.hasMore,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SyncPullResponse object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SyncPullResponseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'records':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SyncPulledRecord)]),
          ) as BuiltList<SyncPulledRecord>;
          result.records.replace(valueDes);
          break;
        case r'next_cursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.nextCursor = valueDes;
          break;
        case r'has_more':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(bool),
          ) as bool;
          result.hasMore = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SyncPullResponse deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SyncPullResponseBuilder();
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


