import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../data/remote/core_api_client.dart';
import '../data/local/balances.dart';
import '../data/local/repositories/bundled_ingestion.dart';
import '../data/local/repositories/ingestion_repository.dart';

bool get supportsDemoSms => !kIsWeb && Platform.isAndroid;

const captureChannel = MethodChannel('ir.smartfinance/capture');

Future<void> publishAllowList(IngestionRepository ingestion) =>
    captureChannel.invokeMethod<void>('updateAllowList', {
      'senders': ingestion.smsSenders,
      'packages': ingestion.notificationPackages,
    });

final demoIngestionProvider = FutureProvider<IngestionRepository>((ref) async {
  final database = ref.watch(localDatabaseProvider.future);
  final api = ref.watch(coreApiClientProvider);
  final tokens = ref.watch(tokenStoreProvider);
  var current = true;
  ref.onDispose(() => current = false);
  var authenticated = false;
  try {
    authenticated = await tokens.readSession() != null;
  } on Exception {
    // Secure storage can be unavailable while the device is locked.
  }
  final ingestion = await openBundledIngestion(
    database,
    authenticated ? api : null,
  );
  if (current) {
    try {
      await publishAllowList(ingestion);
    } on PlatformException {
      // The next permission request or startup retries the native write.
    } on MissingPluginException {
      // Local parsing also works on hosts without the Android channel.
    }
  }
  return ingestion;
});
