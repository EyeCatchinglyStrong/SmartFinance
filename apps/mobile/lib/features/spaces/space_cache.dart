import '../../data/remote/core_api_client.dart';

class SpacesSnapshot {
  const SpacesSnapshot(this.list, this.fetchedAt, {this.offline = false});
  final SpaceListDto list;
  final DateTime fetchedAt;
  final bool offline;
}

// Session-only until the Drift migration in #574 is authorized.
class SpaceCache {
  String? _owner;
  SpacesSnapshot? _snapshot;

  void clear() {
    _owner = null;
    _snapshot = null;
  }

  void save(String owner, SpacesSnapshot value) {
    _owner = owner;
    _snapshot = value;
  }

  SpacesSnapshot? offline(String owner) {
    final value = _snapshot;
    if (_owner != owner || value == null) return null;
    return SpacesSnapshot(value.list, value.fetchedAt, offline: true);
  }
}
