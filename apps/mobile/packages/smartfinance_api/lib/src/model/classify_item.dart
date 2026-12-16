//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'classify_item.g.dart';

/// ClassifyItem
///
/// Properties:
/// * [itemId] 
/// * [merchantText] - Scrubbed on device; scrubbed again by core and AI
/// * [merchantKey] 
/// * [direction] 
/// * [amountBucket] - floor(log10(amount_minor)); never the exact amount
/// * [bankId] 
/// * [txnType] 
/// * [locale] 
@BuiltValue()
abstract class ClassifyItem implements Built<ClassifyItem, ClassifyItemBuilder> {
  @BuiltValueField(wireName: r'item_id')
  String get itemId;

  /// Scrubbed on device; scrubbed again by core and AI
  @BuiltValueField(wireName: r'merchant_text')
  String get merchantText;

  @BuiltValueField(wireName: r'merchant_key')
  String get merchantKey;

  @BuiltValueField(wireName: r'direction')
  ClassifyItemDirectionEnum get direction;
  // enum directionEnum {  debit,  credit,  };

  /// floor(log10(amount_minor)); never the exact amount
  @BuiltValueField(wireName: r'amount_bucket')
  int get amountBucket;

  @BuiltValueField(wireName: r'bank_id')
  String? get bankId;

  @BuiltValueField(wireName: r'txn_type')
  ClassifyItemTxnTypeEnum get txnType;
  // enum txnTypeEnum {  purchase,  transfer_in,  transfer_out,  atm,  fee,  salary,  refund,  other,  };

  @BuiltValueField(wireName: r'locale')
  ClassifyItemLocaleEnum? get locale;
  // enum localeEnum {  fa,  en,  };

  ClassifyItem._();

  factory ClassifyItem([void updates(ClassifyItemBuilder b)]) = _$ClassifyItem;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(ClassifyItemBuilder b) => b
      ..locale = ClassifyItemLocaleEnum.valueOf('fa');

  @BuiltValueSerializer(custom: true)
  static Serializer<ClassifyItem> get serializer => _$ClassifyItemSerializer();
}

class _$ClassifyItemSerializer implements PrimitiveSerializer<ClassifyItem> {
  @override
  final Iterable<Type> types = const [ClassifyItem, _$ClassifyItem];

  @override
  final String wireName = r'ClassifyItem';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    ClassifyItem object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'item_id';
    yield serializers.serialize(
      object.itemId,
      specifiedType: const FullType(String),
    );
    yield r'merchant_text';
    yield serializers.serialize(
      object.merchantText,
      specifiedType: const FullType(String),
    );
    yield r'merchant_key';
    yield serializers.serialize(
      object.merchantKey,
      specifiedType: const FullType(String),
    );
    yield r'direction';
    yield serializers.serialize(
      object.direction,
      specifiedType: const FullType(ClassifyItemDirectionEnum),
    );
    yield r'amount_bucket';
    yield serializers.serialize(
      object.amountBucket,
      specifiedType: const FullType(int),
    );
    if (object.bankId != null) {
      yield r'bank_id';
      yield serializers.serialize(
        object.bankId,
        specifiedType: const FullType(String),
      );
    }
    yield r'txn_type';
    yield serializers.serialize(
      object.txnType,
      specifiedType: const FullType(ClassifyItemTxnTypeEnum),
    );
    if (object.locale != null) {
      yield r'locale';
      yield serializers.serialize(
        object.locale,
        specifiedType: const FullType(ClassifyItemLocaleEnum),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    ClassifyItem object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required ClassifyItemBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'item_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.itemId = valueDes;
          break;
        case r'merchant_text':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.merchantText = valueDes;
          break;
        case r'merchant_key':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.merchantKey = valueDes;
          break;
        case r'direction':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ClassifyItemDirectionEnum),
          ) as ClassifyItemDirectionEnum;
          result.direction = valueDes;
          break;
        case r'amount_bucket':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.amountBucket = valueDes;
          break;
        case r'bank_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.bankId = valueDes;
          break;
        case r'txn_type':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(ClassifyItemTxnTypeEnum),
          ) as ClassifyItemTxnTypeEnum;
          result.txnType = valueDes;
          break;
        case r'locale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(ClassifyItemLocaleEnum),
          ) as ClassifyItemLocaleEnum?;
          if (valueDes == null) continue;
          result.locale = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  ClassifyItem deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = ClassifyItemBuilder();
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


class ClassifyItemDirectionEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'debit')
  static const ClassifyItemDirectionEnum debit = _$classifyItemDirectionEnum_debit;
  @BuiltValueEnumConst(wireName: r'credit')
  static const ClassifyItemDirectionEnum credit = _$classifyItemDirectionEnum_credit;

  static Serializer<ClassifyItemDirectionEnum> get serializer => _$classifyItemDirectionEnumSerializer;

  const ClassifyItemDirectionEnum._(String name): super(name);

  static BuiltSet<ClassifyItemDirectionEnum> get values => _$classifyItemDirectionEnumValues;
  static ClassifyItemDirectionEnum valueOf(String name) => _$classifyItemDirectionEnumValueOf(name);
}

class ClassifyItemTxnTypeEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'purchase')
  static const ClassifyItemTxnTypeEnum purchase = _$classifyItemTxnTypeEnum_purchase;
  @BuiltValueEnumConst(wireName: r'transfer_in')
  static const ClassifyItemTxnTypeEnum transferIn = _$classifyItemTxnTypeEnum_transferIn;
  @BuiltValueEnumConst(wireName: r'transfer_out')
  static const ClassifyItemTxnTypeEnum transferOut = _$classifyItemTxnTypeEnum_transferOut;
  @BuiltValueEnumConst(wireName: r'atm')
  static const ClassifyItemTxnTypeEnum atm = _$classifyItemTxnTypeEnum_atm;
  @BuiltValueEnumConst(wireName: r'fee')
  static const ClassifyItemTxnTypeEnum fee = _$classifyItemTxnTypeEnum_fee;
  @BuiltValueEnumConst(wireName: r'salary')
  static const ClassifyItemTxnTypeEnum salary = _$classifyItemTxnTypeEnum_salary;
  @BuiltValueEnumConst(wireName: r'refund')
  static const ClassifyItemTxnTypeEnum refund = _$classifyItemTxnTypeEnum_refund;
  @BuiltValueEnumConst(wireName: r'other')
  static const ClassifyItemTxnTypeEnum other = _$classifyItemTxnTypeEnum_other;

  static Serializer<ClassifyItemTxnTypeEnum> get serializer => _$classifyItemTxnTypeEnumSerializer;

  const ClassifyItemTxnTypeEnum._(String name): super(name);

  static BuiltSet<ClassifyItemTxnTypeEnum> get values => _$classifyItemTxnTypeEnumValues;
  static ClassifyItemTxnTypeEnum valueOf(String name) => _$classifyItemTxnTypeEnumValueOf(name);
}

class ClassifyItemLocaleEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'fa')
  static const ClassifyItemLocaleEnum fa = _$classifyItemLocaleEnum_fa;
  @BuiltValueEnumConst(wireName: r'en')
  static const ClassifyItemLocaleEnum en = _$classifyItemLocaleEnum_en;

  static Serializer<ClassifyItemLocaleEnum> get serializer => _$classifyItemLocaleEnumSerializer;

  const ClassifyItemLocaleEnum._(String name): super(name);

  static BuiltSet<ClassifyItemLocaleEnum> get values => _$classifyItemLocaleEnumValues;
  static ClassifyItemLocaleEnum valueOf(String name) => _$classifyItemLocaleEnumValueOf(name);
}

