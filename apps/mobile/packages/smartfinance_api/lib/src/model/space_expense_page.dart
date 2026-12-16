//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/space_expense.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_expense_page.g.dart';

/// SpaceExpensePage
///
/// Properties:
/// * [items] 
/// * [nextCursor] 
@BuiltValue()
abstract class SpaceExpensePage implements Built<SpaceExpensePage, SpaceExpensePageBuilder> {
  @BuiltValueField(wireName: r'items')
  BuiltList<SpaceExpense> get items;

  @BuiltValueField(wireName: r'next_cursor')
  String? get nextCursor;

  SpaceExpensePage._();

  factory SpaceExpensePage([void updates(SpaceExpensePageBuilder b)]) = _$SpaceExpensePage;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceExpensePageBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceExpensePage> get serializer => _$SpaceExpensePageSerializer();
}

class _$SpaceExpensePageSerializer implements PrimitiveSerializer<SpaceExpensePage> {
  @override
  final Iterable<Type> types = const [SpaceExpensePage, _$SpaceExpensePage];

  @override
  final String wireName = r'SpaceExpensePage';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceExpensePage object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'items';
    yield serializers.serialize(
      object.items,
      specifiedType: const FullType(BuiltList, [FullType(SpaceExpense)]),
    );
    yield r'next_cursor';
    yield object.nextCursor == null ? null : serializers.serialize(
      object.nextCursor,
      specifiedType: const FullType.nullable(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceExpensePage object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceExpensePageBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'items':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(BuiltList, [FullType(SpaceExpense)]),
          ) as BuiltList<SpaceExpense>;
          result.items.replace(valueDes);
          break;
        case r'next_cursor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.nextCursor = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceExpensePage deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceExpensePageBuilder();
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


