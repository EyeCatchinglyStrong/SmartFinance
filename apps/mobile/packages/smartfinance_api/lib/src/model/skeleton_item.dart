//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'skeleton_item.g.dart';

/// SkeletonItem
///
/// Properties:
/// * [bankId] 
/// * [senderId] 
/// * [skeletonText] - Placeholders only: [مبلغ] [کارت] [مانده] [تاریخ] [ساعت] [کد] [نام] [متن]
/// * [skeletonHash] 
@BuiltValue()
abstract class SkeletonItem implements Built<SkeletonItem, SkeletonItemBuilder> {
  @BuiltValueField(wireName: r'bank_id')
  String get bankId;

  @BuiltValueField(wireName: r'sender_id')
  String get senderId;

  /// Placeholders only: [مبلغ] [کارت] [مانده] [تاریخ] [ساعت] [کد] [نام] [متن]
  @BuiltValueField(wireName: r'skeleton_text')
  String get skeletonText;

  @BuiltValueField(wireName: r'skeleton_hash')
  String get skeletonHash;

  SkeletonItem._();

  factory SkeletonItem([void updates(SkeletonItemBuilder b)]) = _$SkeletonItem;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SkeletonItemBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SkeletonItem> get serializer => _$SkeletonItemSerializer();
}

class _$SkeletonItemSerializer implements PrimitiveSerializer<SkeletonItem> {
  @override
  final Iterable<Type> types = const [SkeletonItem, _$SkeletonItem];

  @override
  final String wireName = r'SkeletonItem';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SkeletonItem object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'bank_id';
    yield serializers.serialize(
      object.bankId,
      specifiedType: const FullType(String),
    );
    yield r'sender_id';
    yield serializers.serialize(
      object.senderId,
      specifiedType: const FullType(String),
    );
    yield r'skeleton_text';
    yield serializers.serialize(
      object.skeletonText,
      specifiedType: const FullType(String),
    );
    yield r'skeleton_hash';
    yield serializers.serialize(
      object.skeletonHash,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SkeletonItem object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SkeletonItemBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'bank_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.bankId = valueDes;
          break;
        case r'sender_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.senderId = valueDes;
          break;
        case r'skeleton_text':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.skeletonText = valueDes;
          break;
        case r'skeleton_hash':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.skeletonHash = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SkeletonItem deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SkeletonItemBuilder();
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


