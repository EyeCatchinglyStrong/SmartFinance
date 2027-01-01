import 'package:flutter/services.dart';

const _channel = MethodChannel('ir.smartfinance/window');

/// Whether [location] shows S02 (dashboard and what opens over it), S05
/// (transaction detail) or S15 (privacy), which must not be captured.
bool isSecureLocation(String location) {
  final segments = Uri.parse(location).pathSegments;
  if (segments.isEmpty) return false;
  return switch (segments.first) {
    'dashboard' || 'privacy' => true,
    'ledger' =>
      segments.length > 1 &&
          !const {'new', 'filter', 'trash'}.contains(segments[1]),
    _ => false,
  };
}

/// Turns Android's `FLAG_SECURE` on or off. Other platforms have no handler.
Future<void> setWindowSecure(bool secure) async {
  try {
    await _channel.invokeMethod<void>('setSecure', secure);
  } on MissingPluginException {
    // No native side (tests, desktop, iOS).
  }
}
