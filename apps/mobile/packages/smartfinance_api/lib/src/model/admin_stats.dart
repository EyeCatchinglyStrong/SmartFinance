//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_stats.g.dart';

/// AdminStats
///
/// Properties:
/// * [usersTotal] 
/// * [devicesGuest] 
/// * [devicesLinked] 
/// * [otpSent24h] 
/// * [otpFailed24h] 
/// * [generatedAt] 
@BuiltValue()
abstract class AdminStats implements Built<AdminStats, AdminStatsBuilder> {
  @BuiltValueField(wireName: r'users_total')
  int get usersTotal;

  @BuiltValueField(wireName: r'devices_guest')
  int get devicesGuest;

  @BuiltValueField(wireName: r'devices_linked')
  int get devicesLinked;

  @BuiltValueField(wireName: r'otp_sent_24h')
  int get otpSent24h;

  @BuiltValueField(wireName: r'otp_failed_24h')
  int get otpFailed24h;

  @BuiltValueField(wireName: r'generated_at')
  DateTime get generatedAt;

  AdminStats._();

  factory AdminStats([void updates(AdminStatsBuilder b)]) = _$AdminStats;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminStatsBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminStats> get serializer => _$AdminStatsSerializer();
}

class _$AdminStatsSerializer implements PrimitiveSerializer<AdminStats> {
  @override
  final Iterable<Type> types = const [AdminStats, _$AdminStats];

  @override
  final String wireName = r'AdminStats';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminStats object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'users_total';
    yield serializers.serialize(
      object.usersTotal,
      specifiedType: const FullType(int),
    );
    yield r'devices_guest';
    yield serializers.serialize(
      object.devicesGuest,
      specifiedType: const FullType(int),
    );
    yield r'devices_linked';
    yield serializers.serialize(
      object.devicesLinked,
      specifiedType: const FullType(int),
    );
    yield r'otp_sent_24h';
    yield serializers.serialize(
      object.otpSent24h,
      specifiedType: const FullType(int),
    );
    yield r'otp_failed_24h';
    yield serializers.serialize(
      object.otpFailed24h,
      specifiedType: const FullType(int),
    );
    yield r'generated_at';
    yield serializers.serialize(
      object.generatedAt,
      specifiedType: const FullType(DateTime),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminStats object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(serializers, object, specifiedType: specifiedType).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminStatsBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'users_total':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.usersTotal = valueDes;
          break;
        case r'devices_guest':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.devicesGuest = valueDes;
          break;
        case r'devices_linked':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.devicesLinked = valueDes;
          break;
        case r'otp_sent_24h':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.otpSent24h = valueDes;
          break;
        case r'otp_failed_24h':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(int),
          ) as int;
          result.otpFailed24h = valueDes;
          break;
        case r'generated_at':
          final valueDes = serializers.deserialize(
            value,
            specifiedType: const FullType(DateTime),
          ) as DateTime;
          result.generatedAt = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminStats deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminStatsBuilder();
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


