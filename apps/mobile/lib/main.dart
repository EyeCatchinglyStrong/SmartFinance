import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/local/maintenance.dart';

export 'ingestion/ingest_main.dart' show ingestMain;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SmartFinanceApp()));
  unawaited(_registerMaintenance());
}

Future<void> _registerMaintenance() async {
  try {
    await scheduleLocalMaintenance();
  } on Exception {
    debugPrint('Could not schedule local database maintenance.');
  }
}
