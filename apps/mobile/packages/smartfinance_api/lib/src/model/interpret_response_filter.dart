//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:smartfinance_api/src/model/interpret_response_filter_merchants_inner.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'interpret_response_filter.g.dart';

/// InterpretResponseFilter
///
/// Properties:
/// * [categoryIds] 
/// * [merchants] 
/// * [direction] 
/// * [jalaliFrom] 
/// * [jalaliTo] 
/// * [amountMinMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [amountMaxMinor] - Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
/// * [textTerms] 
@BuiltValue()
abstract class InterpretResponseFilter implements Built<InterpretResponseFilter, InterpretResponseFilterBuilder> {
  @BuiltValueField(wireName: r'category_ids')
  BuiltList<String>? get categoryIds;

  @BuiltValueField(wireName: r'merchants')
  BuiltList<InterpretResponseFilterMerchantsInner>? get merchants;

  @BuiltValueField(wireName: r'direction')
  InterpretResponseFilterDirectionEnum? get direction;
  // enum directionEnum {  debit,  credit,  ,  };

  @BuiltValueField(wireName: r'jalali_from')
  String? get jalaliFrom;

  @BuiltValueField(wireName: r'jalali_to')
  String? get jalaliTo;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'amount_min_minor')
  String? get amountMinMinor;

  /// Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
  @BuiltValueField(wireName: r'amount_max_minor')
  String? get amountMaxMinor;

  @BuiltValueField(wireName: r'text_terms')
  BuiltList<String>? get textTerms;

  InterpretResponseFilter._();

  factory InterpretResponseFilter([void updates(InterpretResponseFilterBuilder b)]) = _$InterpretResponseFilter;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InterpretResponseFilterBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InterpretResponseFilter> get serializer => _$InterpretResponseFilterSerializer();
}

class _$InterpretResponseFilterSerializer implements PrimitiveSerializer<InterpretResponseFilter> {
  @override
  final Iterable<Type> types = const [InterpretResponseFilter, _$InterpretResponseFilter];

  @override
  final String wireName = r'InterpretResponseFilter';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InterpretResponseFilter object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    if (object.categoryIds != null) {
      yield r'category_ids';
      yield serializers.serialize(
        object.categoryIds,
        specifiedType: const FullType(BuiltList, [FullType(String)]),
      );
    }
    if (object.merchants != null) {
      yield r'merchants';
      yield serializers.serialize(
        object.merchants,
        specifiedType: const FullType(BuiltList, [FullType(InterpretResponseFilterMerchantsInner)]),
      );
    }
    if (object.direction != null) {
      yield r'direction';
      yield serializers.serialize(
        object.direction,
        specifiedType: const FullType(InterpretResponseFilterDirectionEnum),
      );
    }
    if (object.jalaliFrom != null) {
      yield r'jalali_from';
      yield serializers.serialize(
        object.jalaliFrom,
        specifiedType: const FullType(String),
      );
    }
    if (object.jalaliTo != null) {
      yield r'jalali_to';
      yield serializers.serialize(
        object.jalaliTo,
        specifiedType: const FullType(String),
      );
    }
    if (object.amountMinMinor != null) {
      yield r'amount_min_minor';
      yield serializers.serialize(
        object.amountMinMinor,
        specifiedType: const FullType(String),
      );
    }
    if (object.amountMaxMinor != null) {
      yield r'amount_max_minor';
      yield serializers.serialize(
        object.amountMaxMinor,
        specifiedType: const FullType(String),
      );
    }
    if (object.textTerms != null) {
      yield r'text_terms';
      yield serializers.serialize(
        object.textTerms,
        specifiedType: const FullType(BuiltList, [FullType(String)]),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    InterpretResponseFilter object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required InterpretResponseFilterBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'category_ids':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(String)]),
          ) as BuiltList<String>?;
          if (valueDes == null) continue;
          result.categoryIds.replace(valueDes);
          break;
        case r'merchants':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(InterpretResponseFilterMerchantsInner)]),
          ) as BuiltList<InterpretResponseFilterMerchantsInner>?;
          if (valueDes == null) continue;
          result.merchants.replace(valueDes);
          break;
        case r'direction':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(InterpretResponseFilterDirectionEnum),
          ) as InterpretResponseFilterDirectionEnum?;
          if (valueDes == null) continue;
          result.direction = valueDes;
          break;
        case r'jalali_from':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.jalaliFrom = valueDes;
          break;
        case r'jalali_to':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.jalaliTo = valueDes;
          break;
        case r'amount_min_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.amountMinMinor = valueDes;
          break;
        case r'amount_max_minor':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.amountMaxMinor = valueDes;
          break;
        case r'text_terms':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(BuiltList, [FullType(String)]),
          ) as BuiltList<String>?;
          if (valueDes == null) continue;
          result.textTerms.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InterpretResponseFilter deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InterpretResponseFilterBuilder();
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


class InterpretResponseFilterDirectionEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'debit')
  static const InterpretResponseFilterDirectionEnum debit = _$interpretResponseFilterDirectionEnum_debit;
  @BuiltValueEnumConst(wireName: r'credit')
  static const InterpretResponseFilterDirectionEnum credit = _$interpretResponseFilterDirectionEnum_credit;
  @BuiltValueEnumConst(wireName: r'')
  static const InterpretResponseFilterDirectionEnum empty = _$interpretResponseFilterDirectionEnum_empty;

  static Serializer<InterpretResponseFilterDirectionEnum> get serializer => _$interpretResponseFilterDirectionEnumSerializer;

  const InterpretResponseFilterDirectionEnum._(String name): super(name);

  static BuiltSet<InterpretResponseFilterDirectionEnum> get values => _$interpretResponseFilterDirectionEnumValues;
  static InterpretResponseFilterDirectionEnum valueOf(String name) => _$interpretResponseFilterDirectionEnumValueOf(name);
}

