//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'dashboard_category_total.g.dart';

/// DashboardCategoryTotal
///
/// Properties:
/// * [categoryId] 
/// * [expenseMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [count] 
@BuiltValue()
abstract class DashboardCategoryTotal implements Built<DashboardCategoryTotal, DashboardCategoryTotalBuilder> {
  @BuiltValueField(wireName: r'category_id')
  String get categoryId;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'expense_minor')
  String get expenseMinor;

  @BuiltValueField(wireName: r'count')
  int get count;

  DashboardCategoryTotal._();

  factory DashboardCategoryTotal([void updates(DashboardCategoryTotalBuilder b)]) = _$DashboardCategoryTotal;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(DashboardCategoryTotalBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<DashboardCategoryTotal> get serializer => _$DashboardCategoryTotalSerializer();
}

class _$DashboardCategoryTotalSerializer implements PrimitiveSerializer<DashboardCategoryTotal> {
  @override
  final Iterable<Type> types = const [DashboardCategoryTotal, _$DashboardCategoryTotal];

  @override
  final String wireName = r'DashboardCategoryTotal';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    DashboardCategoryTotal object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'category_id';
    yield serializers.serialize(
      object.categoryId,
      specifiedType: const FullType(String),
    );
    yield r'expense_minor';
    yield serializers.serialize(
      object.expenseMinor,
      specifiedType: const FullType(String),
    );
    yield r'count';
    yield serializers.serialize(
      object.count,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    DashboardCategoryTotal object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required DashboardCategoryTotalBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'category_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.categoryId = valueDes;
          break;
        case r'expense_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.expenseMinor = valueDes;
          break;
        case r'count':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.count = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  DashboardCategoryTotal deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = DashboardCategoryTotalBuilder();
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


