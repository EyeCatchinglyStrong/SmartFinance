import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Age of the latest pending capture. A drained inbox has no timestamp.
final captureAgeDaysProvider = FutureProvider.autoDispose<int?>((ref) async {
  const channel = MethodChannel('ir.smartfinance/capture');
  try {
    final stats = await channel.invokeMapMethod<String, dynamic>('inboxStats');
    final timestamp = stats?['lastCapturedAt'];
    final now = DateTime.now().millisecondsSinceEpoch;
    if (timestamp is! int || timestamp <= 0 || timestamp > now) return null;
    return Duration(milliseconds: now - timestamp).inDays;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
});
