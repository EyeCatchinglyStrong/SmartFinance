//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:smartfinance_api/src/model/space_summary_last_expense.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'space_summary.g.dart';

/// SpaceSummary
///
/// Properties:
/// * [id] 
/// * [name] 
/// * [memberCount] 
/// * [myBalanceMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [totalSpentMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [lastExpense] 
/// * [updatedAt] 
@BuiltValue()
abstract class SpaceSummary implements Built<SpaceSummary, SpaceSummaryBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  @BuiltValueField(wireName: r'member_count')
  int get memberCount;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'my_balance_minor')
  String get myBalanceMinor;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'total_spent_minor')
  String get totalSpentMinor;

  @BuiltValueField(wireName: r'last_expense')
  SpaceSummaryLastExpense? get lastExpense;

  @BuiltValueField(wireName: r'updated_at')
  DateTime get updatedAt;

  SpaceSummary._();

  factory SpaceSummary([void updates(SpaceSummaryBuilder b)]) = _$SpaceSummary;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(SpaceSummaryBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<SpaceSummary> get serializer => _$SpaceSummarySerializer();
}

class _$SpaceSummarySerializer implements PrimitiveSerializer<SpaceSummary> {
  @override
  final Iterable<Type> types = const [SpaceSummary, _$SpaceSummary];

  @override
  final String wireName = r'SpaceSummary';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    SpaceSummary object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'member_count';
    yield serializers.serialize(
      object.memberCount,
      specifiedType: const FullType(int),
    );
    yield r'my_balance_minor';
    yield serializers.serialize(
      object.myBalanceMinor,
      specifiedType: const FullType(String),
    );
    yield r'total_spent_minor';
    yield serializers.serialize(
      object.totalSpentMinor,
      specifiedType: const FullType(String),
    );
    if (object.lastExpense != null) {
      yield r'last_expense';
      yield serializers.serialize(
        object.lastExpense,
        specifiedType: const FullType.nullable(SpaceSummaryLastExpense),
      );
    }
    yield r'updated_at';
    yield serializers.serialize(
      object.updatedAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    SpaceSummary object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required SpaceSummaryBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.id = valueDes;
          break;
        case r'name':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.name = valueDes;
          break;
        case r'member_count':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.memberCount = valueDes;
          break;
        case r'my_balance_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.myBalanceMinor = valueDes;
          break;
        case r'total_spent_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.totalSpentMinor = valueDes;
          break;
        case r'last_expense':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(SpaceSummaryLastExpense),
          ) as SpaceSummaryLastExpense?;
          if (valueDes == null) continue;
          result.lastExpense.replace(valueDes);
          break;
        case r'updated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.updatedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  SpaceSummary deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = SpaceSummaryBuilder();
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


