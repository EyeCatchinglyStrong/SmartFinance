import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SyncState { unavailable, idle, syncing, error }

typedef ReplicaInfo = ({int count, int devices, DateTime? lastPush});

/// Settings can load before a signed-in session or vault is available.
class SyncStatus extends ChangeNotifier {
  Future<void> get ready async {}
  SyncState get state => SyncState.unavailable;
  bool get enabled => false;
  bool get signedIn => false;
  DateTime? get lastSuccessAt => null;
  Future<void> syncNow() async {}
  Future<void> enable({required bool restore}) async {}
  Future<void> stop({required bool deleteReplica}) async {}
  Future<ReplicaInfo?> replica() async => null;
  void foreground(bool active) {}
  void changed() {}
}

final syncStatusProvider = ChangeNotifierProvider<SyncStatus>(
  (ref) => SyncStatus(),
);
