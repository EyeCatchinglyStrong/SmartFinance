import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/balances.dart';
import '../../data/local/repositories/ledger_storage.dart';

final ledgerSearchProvider = StreamProvider.autoDispose
    .family<Set<String>, String>((ref, query) async* {
      if (kIsWeb || !Platform.isAndroid || query.trim().isEmpty) {
        yield const {};
        return;
      }
      final storage = LedgerStorage(
        await ref.watch(localDatabaseProvider.future),
      );
      yield* storage.watchSearchMatches(query);
    });
