//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_summary_last_expense.g.dart';

/// SpaceSummaryLastExpense
///
/// Properties:
/// * [description] 
/// * [paidByNickname] 
@BuiltValue()
abstract class SpaceSummaryLastExpense implements Built<SpaceSummaryLastExpense, SpaceSummaryLastExpenseBuilder> {
  @BuiltValueField(wireName: r'description')
  String? get description;

  @BuiltValueField(wireName: r'paid_by_nickname')
  String? get paidByNickname;

  SpaceSummaryLastExpense._();

  factory SpaceSummaryLastExpense([void updates(SpaceSummaryLastExpenseBuilder b)]) = _$SpaceSummaryLastExpense;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceSummaryLastExpenseBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceSummaryLastExpense> get serializer => _$SpaceSummaryLastExpenseSerializer();
}

class _$SpaceSummaryLastExpenseSerializer implements PrimitiveSerializer<SpaceSummaryLastExpense> {
  @override
  final Iterable<Type> types = const [SpaceSummaryLastExpense, _$SpaceSummaryLastExpense];

  @override
  final String wireName = r'SpaceSummaryLastExpense';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceSummaryLastExpense object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.description != null) {
      yield r'description';
      yield serializers.serialize(
        object.description,
        specifiedType: const FullType(String),
      );
    }
    if (object.paidByNickname != null) {
      yield r'paid_by_nickname';
      yield serializers.serialize(
        object.paidByNickname,
        specifiedType: const FullType(String),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceSummaryLastExpense object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceSummaryLastExpenseBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'description':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.description = valueDes;
          break;
        case r'paid_by_nickname':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.paidByNickname = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceSummaryLastExpense deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceSummaryLastExpenseBuilder();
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


