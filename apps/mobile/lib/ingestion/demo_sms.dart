import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/core_api_client.dart';
import '../data/local/balances.dart';
import '../data/local/repositories/bundled_ingestion.dart';
import '../data/local/repositories/ingestion_repository.dart';

bool get supportsDemoSms => !kIsWeb && Platform.isAndroid;

final demoIngestionProvider = FutureProvider<IngestionRepository>((ref) {
  return openBundledIngestion(
    ref.watch(localDatabaseProvider.future),
    ref.watch(coreApiClientProvider),
  );
});
