// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'class_level_server.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const ClassLevelServer _$cache = const ClassLevelServer._('cache');
const ClassLevelServer _$dictionary = const ClassLevelServer._('dictionary');
const ClassLevelServer _$retrieval = const ClassLevelServer._('retrieval');
const ClassLevelServer _$llm = const ClassLevelServer._('llm');
const ClassLevelServer _$none = const ClassLevelServer._('none');

ClassLevelServer _$valueOf(String name) {
  switch (name) {
    case 'cache':
      return _$cache;
    case 'dictionary':
      return _$dictionary;
    case 'retrieval':
      return _$retrieval;
    case 'llm':
      return _$llm;
    case 'none':
      return _$none;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<ClassLevelServer> _$values =
    BuiltSet<ClassLevelServer>(const <ClassLevelServer>[
  _$cache,
  _$dictionary,
  _$retrieval,
  _$llm,
  _$none,
]);

class _$ClassLevelServerMeta {
  const _$ClassLevelServerMeta();
  ClassLevelServer get cache => _$cache;
  ClassLevelServer get dictionary => _$dictionary;
  ClassLevelServer get retrieval => _$retrieval;
  ClassLevelServer get llm => _$llm;
  ClassLevelServer get none => _$none;
  ClassLevelServer valueOf(String name) => _$valueOf(name);
  BuiltSet<ClassLevelServer> get values => _$values;
}

abstract class _$ClassLevelServerMixin {
  // ignore: non_constant_identifier_names
  _$ClassLevelServerMeta get ClassLevelServer => const _$ClassLevelServerMeta();
}

Serializer<ClassLevelServer> _$classLevelServerSerializer =
    _$ClassLevelServerSerializer();

class _$ClassLevelServerSerializer
    implements PrimitiveSerializer<ClassLevelServer> {
  static const Map<String, Object> _toWire = const <String, Object>{
    'cache': 'cache',
    'dictionary': 'dictionary',
    'retrieval': 'retrieval',
    'llm': 'llm',
    'none': 'none',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'cache': 'cache',
    'dictionary': 'dictionary',
    'retrieval': 'retrieval',
    'llm': 'llm',
    'none': 'none',
  };

  @override
  final Iterable<Type> types = const <Type>[ClassLevelServer];
  @override
  final String wireName = 'ClassLevelServer';

  @override
  Object serialize(Serializers serializers, ClassLevelServer object,
          {FullType specifiedType = FullType.unspecified}) =>
      _toWire[object.name] ?? object.name;

  @override
  ClassLevelServer deserialize(Serializers serializers, Object serialized,
          {FullType specifiedType = FullType.unspecified}) =>
      ClassLevelServer.valueOf(
          _fromWire[serialized] ?? (serialized is String ? serialized : ''));
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
