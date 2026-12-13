/// Deterministic Last-Write-Wins (LWW) conflict resolution for Cloud Sync (016).
///
/// Exact Dart mirror of Go `services/core/internal/usecase/sync.CompareLWW`:
/// orders records by `(updatedAt UTC, version, deviceId)` lexicographically so
/// mobile and server converge identically on every conflict.
enum LwwOutcome {
  apply,
  stale,
  noop,
}

class LwwVersion {
  const LwwVersion({
    required this.updatedAt,
    required this.version,
    required this.deviceId,
    this.deleted = false,
  });

  final DateTime updatedAt;
  final int version;
  final String deviceId;
  final bool deleted;
}

class SyncLwwResolver {
  const SyncLwwResolver._();

  static LwwOutcome compare(LwwVersion current, LwwVersion incoming) {
    final curTs = current.updatedAt.toUtc();
    final incTs = incoming.updatedAt.toUtc();
    if (incTs.isAfter(curTs)) return LwwOutcome.apply;
    if (incTs.isBefore(curTs)) return LwwOutcome.stale;

    if (incoming.version > current.version) return LwwOutcome.apply;
    if (incoming.version < current.version) return LwwOutcome.stale;

    final deviceCmp = incoming.deviceId.compareTo(current.deviceId);
    if (deviceCmp > 0) return LwwOutcome.apply;
    if (deviceCmp < 0) return LwwOutcome.stale;

    return LwwOutcome.noop;
  }
}
