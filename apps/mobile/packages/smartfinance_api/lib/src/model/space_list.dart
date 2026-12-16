//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/space_summary.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_list.g.dart';

/// SpaceList
///
/// Properties:
/// * [totalBalanceMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [spaces] 
@BuiltValue()
abstract class SpaceList implements Built<SpaceList, SpaceListBuilder> {
  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'total_balance_minor')
  String get totalBalanceMinor;

  @BuiltValueField(wireName: r'spaces')
  BuiltList<SpaceSummary> get spaces;

  SpaceList._();

  factory SpaceList([void updates(SpaceListBuilder b)]) = _$SpaceList;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceListBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceList> get serializer => _$SpaceListSerializer();
}

class _$SpaceListSerializer implements PrimitiveSerializer<SpaceList> {
  @override
  final Iterable<Type> types = const [SpaceList, _$SpaceList];

  @override
  final String wireName = r'SpaceList';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceList object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'total_balance_minor';
    yield serializers.serialize(
      object.totalBalanceMinor,
      specifiedType: const FullType(String),
    );
    yield r'spaces';
    yield serializers.serialize(
      object.spaces,
      specifiedType: const FullType(BuiltList, [FullType(SpaceSummary)]),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceList object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceListBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'total_balance_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.totalBalanceMinor = valueDes;
          break;
        case r'spaces':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SpaceSummary)]),
          ) as BuiltList<SpaceSummary>;
          result.spaces.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceList deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceListBuilder();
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


