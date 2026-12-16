//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'interpret_request.g.dart';

/// InterpretRequest
///
/// Properties:
/// * [query] 
/// * [locale] 
/// * [todayJalali] 
/// * [taxonomyVersion] 
@BuiltValue()
abstract class InterpretRequest implements Built<InterpretRequest, InterpretRequestBuilder> {
  @BuiltValueField(wireName: r'query')
  String get query;

  @BuiltValueField(wireName: r'locale')
  InterpretRequestLocaleEnum get locale;
  // enum localeEnum {  fa,  en,  };

  @BuiltValueField(wireName: r'today_jalali')
  String get todayJalali;

  @BuiltValueField(wireName: r'taxonomy_version')
  int get taxonomyVersion;

  InterpretRequest._();

  factory InterpretRequest([void updates(InterpretRequestBuilder b)]) = _$InterpretRequest;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(InterpretRequestBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<InterpretRequest> get serializer => _$InterpretRequestSerializer();
}

class _$InterpretRequestSerializer implements PrimitiveSerializer<InterpretRequest> {
  @override
  final Iterable<Type> types = const [InterpretRequest, _$InterpretRequest];

  @override
  final String wireName = r'InterpretRequest';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    InterpretRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'query';
    yield serializers.serialize(
      object.query,
      specifiedType: const FullType(String),
    );
    yield r'locale';
    yield serializers.serialize(
      object.locale,
      specifiedType: const FullType(InterpretRequestLocaleEnum),
    );
    yield r'today_jalali';
    yield serializers.serialize(
      object.todayJalali,
      specifiedType: const FullType(String),
    );
    yield r'taxonomy_version';
    yield serializers.serialize(
      object.taxonomyVersion,
      specifiedType: const FullType(int),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    InterpretRequest object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required InterpretRequestBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'query':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.query = valueDes;
          break;
        case r'locale':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(InterpretRequestLocaleEnum),
          ) as InterpretRequestLocaleEnum;
          result.locale = valueDes;
          break;
        case r'today_jalali':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(String),
          ) as String;
          result.todayJalali = valueDes;
          break;
        case r'taxonomy_version':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.taxonomyVersion = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  InterpretRequest deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = InterpretRequestBuilder();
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


class InterpretRequestLocaleEnum extends EnumClass {

  @BuiltValueEnumConst(wireName: r'fa')
  static const InterpretRequestLocaleEnum fa = _$interpretRequestLocaleEnum_fa;
  @BuiltValueEnumConst(wireName: r'en')
  static const InterpretRequestLocaleEnum en = _$interpretRequestLocaleEnum_en;

  static Serializer<InterpretRequestLocaleEnum> get serializer => _$interpretRequestLocaleEnumSerializer;

  const InterpretRequestLocaleEnum._(String name): super(name);

  static BuiltSet<InterpretRequestLocaleEnum> get values => _$interpretRequestLocaleEnumValues;
  static InterpretRequestLocaleEnum valueOf(String name) => _$interpretRequestLocaleEnumValueOf(name);
}

