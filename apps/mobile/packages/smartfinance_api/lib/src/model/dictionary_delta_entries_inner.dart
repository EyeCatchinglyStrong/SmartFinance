//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'dictionary_delta_entries_inner.g.dart';

/// DictionaryDeltaEntriesInner
///
/// Properties:
/// * [merchantKey] 
/// * [displayNameFa] 
/// * [categoryId] 
/// * [aliases] 
/// * [removed] 
@BuiltValue()
abstract class DictionaryDeltaEntriesInner implements Built<DictionaryDeltaEntriesInner, DictionaryDeltaEntriesInnerBuilder> {
  @BuiltValueField(wireName: r'merchant_key')
  String get merchantKey;

  @BuiltValueField(wireName: r'display_name_fa')
  String? get displayNameFa;

  @BuiltValueField(wireName: r'category_id')
  String get categoryId;

  @BuiltValueField(wireName: r'aliases')
  BuiltList<String>? get aliases;

  @BuiltValueField(wireName: r'removed')
  bool? get removed;

  DictionaryDeltaEntriesInner._();

  factory DictionaryDeltaEntriesInner([void updates(DictionaryDeltaEntriesInnerBuilder b)]) = _$DictionaryDeltaEntriesInner;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DictionaryDeltaEntriesInnerBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DictionaryDeltaEntriesInner> get serializer => _$DictionaryDeltaEntriesInnerSerializer();
}

class _$DictionaryDeltaEntriesInnerSerializer implements PrimitiveSerializer<DictionaryDeltaEntriesInner> {
  @override
  final Iterable<Type> types = const [DictionaryDeltaEntriesInner, _$DictionaryDeltaEntriesInner];

  @override
  final String wireName = r'DictionaryDeltaEntriesInner';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DictionaryDeltaEntriesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'merchant_key';
    yield serializers.serialize(
      object.merchantKey,
      specifiedType: const FullType(String),
    );
    if (object.displayNameFa != null) {
      yield r'display_name_fa';
      yield serializers.serialize(
        object.displayNameFa,
        specifiedType: const FullType(String),
      );
    }
    yield r'category_id';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    if (object.aliases != null) {
      yield r'aliases';
      yield serializers.serialize(
        object.aliases,
        specifiedType: const FullType(BuiltList, [FullType(String)]),
      );
    }
    if (object.removed != null) {
      yield r'removed';
      yield serializers.serialize(
        object.removed,
        specifiedType: const FullType(bool),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    DictionaryDeltaEntriesInner object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DictionaryDeltaEntriesInnerBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'merchant_key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.merchantKey = valueDes;
          break;
        case r'display_name_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.displayNameFa = valueDes;
          break;
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'aliases':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(String)]),
          ) as BuiltList<String>?;
          if (valueDes == null) continue;
          result.aliases.replace(valueDes);
          break;
        case r'removed':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(bool),
          ) as bool?;
          if (valueDes == null) continue;
          result.removed = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DictionaryDeltaEntriesInner deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DictionaryDeltaEntriesInnerBuilder();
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


