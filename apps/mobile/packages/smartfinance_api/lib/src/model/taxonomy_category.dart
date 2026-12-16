//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'taxonomy_category.g.dart';

/// TaxonomyCategory
///
/// Properties:
/// * [id] 
/// * [parentId] 
/// * [labelFa] 
/// * [labelEn] 
/// * [descriptionFa] 
/// * [icon] 
/// * [colorToken] 
/// * [kind] 
/// * [sortOrder] 
@BuiltValue()
abstract class TaxonomyCategory implements Built<TaxonomyCategory, TaxonomyCategoryBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'parent_id')
  String? get parentId;

  @BuiltValueField(wireName: r'label_fa')
  String get labelFa;

  @BuiltValueField(wireName: r'label_en')
  String get labelEn;

  @BuiltValueField(wireName: r'description_fa')
  String? get descriptionFa;

  @BuiltValueField(wireName: r'icon')
  String get icon;

  @BuiltValueField(wireName: r'color_token')
  String get colorToken;

  @BuiltValueField(wireName: r'kind')
  TaxonomyCategoryKindEnum get kind;
  // enum kindEnum {  expense,  income,  transfer,  neutral,  };

  @BuiltValueField(wireName: r'sort_order')
  int get sortOrder;

  TaxonomyCategory._();

  factory TaxonomyCategory([void updates(TaxonomyCategoryBuilder b)]) = _$TaxonomyCategory;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(TaxonomyCategoryBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<TaxonomyCategory> get serializer => _$TaxonomyCategorySerializer();
}

class _$TaxonomyCategorySerializer implements PrimitiveSerializer<TaxonomyCategory> {
  @override
  final Iterable<Type> types = const [TaxonomyCategory, _$TaxonomyCategory];

  @override
  final String wireName = r'TaxonomyCategory';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    TaxonomyCategory object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    if (object.parentId != null) {
      yield r'parent_id';
      yield serializers.serialize(
        object.parentId,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'label_fa';
    yield serializers.serialize(
      object.labelFa,
      specifiedType: const FullType(String),
    );
    yield r'label_en';
    yield serializers.serialize(
      object.labelEn,
      specifiedType: const FullType(String),
    );
    if (object.descriptionFa != null) {
      yield r'description_fa';
      yield serializers.serialize(
        object.descriptionFa,
        specifiedType: const FullType.nullable(String),
      );
    }
    yield r'icon';
    yield serializers.serialize(
      object.icon,
      specifiedType: const FullType(String),
    );
    yield r'color_token';
    yield serializers.serialize(
      object.colorToken,
      specifiedType: const FullType(String),
    );
    yield r'kind';
    yield serializers.serialize(
      object.kind,
      specifiedType: const FullType(TaxonomyCategoryKindEnum),
    );
    yield r'sort_order';
    yield serializers.serialize(
      object.sortOrder,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    TaxonomyCategory object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required TaxonomyCategoryBuilder result,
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
        case r'parent_id':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.parentId = valueDes;
          break;
        case r'label_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.labelFa = valueDes;
          break;
        case r'label_en':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.labelEn = valueDes;
          break;
        case r'description_fa':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType.nullable(String),
          ) as String?;
          if (valueDes == null) continue;
          result.descriptionFa = valueDes;
          break;
        case r'icon':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.icon = valueDes;
          break;
        case r'color_token':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.colorToken = valueDes;
          break;
        case r'kind':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(TaxonomyCategoryKindEnum),
          ) as TaxonomyCategoryKindEnum;
          result.kind = valueDes;
          break;
        case r'sort_order':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.sortOrder = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  TaxonomyCategory deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = TaxonomyCategoryBuilder();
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


class TaxonomyCategoryKindEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'expense')
  static const TaxonomyCategoryKindEnum expense = _$taxonomyCategoryKindEnum_expense;
  @BuiltValueEnumConst(wireName: r'income')
  static const TaxonomyCategoryKindEnum income = _$taxonomyCategoryKindEnum_income;
  @BuiltValueEnumConst(wireName: r'transfer')
  static const TaxonomyCategoryKindEnum transfer = _$taxonomyCategoryKindEnum_transfer;
  @BuiltValueEnumConst(wireName: r'neutral')
  static const TaxonomyCategoryKindEnum neutral = _$taxonomyCategoryKindEnum_neutral;

  static Serializer<TaxonomyCategoryKindEnum> get serializer => _$taxonomyCategoryKindEnumSerializer;

  const TaxonomyCategoryKindEnum._(String name): super(name);

  static BuiltSet<TaxonomyCategoryKindEnum> get values => _$taxonomyCategoryKindEnumValues;
  static TaxonomyCategoryKindEnum valueOf(String name) => _$taxonomyCategoryKindEnumValueOf(name);
}

