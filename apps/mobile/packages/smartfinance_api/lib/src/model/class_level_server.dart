//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'class_level_server.g.dart';

class ClassLevelServer extends EnumClass {

  @BuiltValueEnumConst(wireName: r'cache')
  static const ClassLevelServer cache = _$cache;
  @BuiltValueEnumConst(wireName: r'dictionary')
  static const ClassLevelServer dictionary = _$dictionary;
  @BuiltValueEnumConst(wireName: r'retrieval')
  static const ClassLevelServer retrieval = _$retrieval;
  @BuiltValueEnumConst(wireName: r'llm')
  static const ClassLevelServer llm = _$llm;
  @BuiltValueEnumConst(wireName: r'none')
  static const ClassLevelServer none = _$none;

  static Serializer<ClassLevelServer> get serializer => _$classLevelServerSerializer;

  const ClassLevelServer._(String name): super(name);

  static BuiltSet<ClassLevelServer> get values => _$values;
  static ClassLevelServer valueOf(String name) => _$valueOf(name);
}

/// Optionally, enum_class can generate a mixin to go with your enum for use
/// with Angular. It exposes your enum constants as getters. So, if you mix it
/// in to your Dart component class, the values become available to the
/// corresponding Angular template.
///
/// Trigger mixin generation by writing a line like this one next to your enum.
abstract class ClassLevelServerMixin = Object with _$ClassLevelServerMixin;

