//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/dictionary_delta_entries_inner.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'dictionary_delta.g.dart';

/// DictionaryDelta
///
/// Properties:
/// * [dictionaryVersion] 
/// * [nextPageToken] 
/// * [entries] 
@BuiltValue()
abstract class DictionaryDelta implements Built<DictionaryDelta, DictionaryDeltaBuilder> {
  @BuiltValueField(wireName: r'dictionary_version')
  int get dictionaryVersion;

  @BuiltValueField(wireName: r'next_page_token')
  String? get nextPageToken;

  @BuiltValueField(wireName: r'entries')
  BuiltList<DictionaryDeltaEntriesInner> get entries;

  DictionaryDelta._();

  factory DictionaryDelta([void updates(DictionaryDeltaBuilder b)]) = _$DictionaryDelta;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DictionaryDeltaBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DictionaryDelta> get serializer => _$DictionaryDeltaSerializer();
}

class _$DictionaryDeltaSerializer implements PrimitiveSerializer<DictionaryDelta> {
  @override
  final Iterable<Type> types = const [DictionaryDelta, _$DictionaryDelta];

  @override
  final String wireName = r'DictionaryDelta';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DictionaryDelta object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'dictionary_version';
    yield serializers.serialize(
      object.dictionaryVersion,
      specifiedType: const FullType(int),
    );
    if (object.nextPageToken != null) {
      yield r'next_page_token';
      yield serializers.serialize(
        object.nextPageToken,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'entries';
    yield serializers.serialize(
      object.entries,
      specifiedType: const FullType(BuiltList, [FullType(DictionaryDeltaEntriesInner)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DictionaryDelta object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DictionaryDeltaBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'dictionary_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.dictionaryVersion = valueDes;
          break;
        case r'next_page_token':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextPageToken = valueDes;
          break;
        case r'entries':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(DictionaryDeltaEntriesInner)]),
          ) as BuiltList<DictionaryDeltaEntriesInner>;
          result.entries.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DictionaryDelta deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DictionaryDeltaBuilder();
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


