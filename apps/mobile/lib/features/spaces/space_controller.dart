import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../data/remote/core_api_client.dart';
import '../auth/data/token_store.dart';
import 'space_cache.dart';

final spacesClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final _cacheProvider = Provider<SpaceCache>((ref) {
  final store = ref.watch(tokenStoreProvider);
  final cache = SpaceCache();
  if (store is SessionClearEvents) {
    final events = (store as SessionClearEvents).sessionClears;
    void reset() {
      cache.clear();
      ref.invalidateSelf();
    }

    events.addListener(reset);
    ref.onDispose(() => events.removeListener(reset));
  }
  ref.onDispose(cache.clear);
  return cache;
});

final spacesProvider = FutureProvider.autoDispose<SpacesSnapshot?>((ref) async {
  final tokens = ref.watch(tokenStoreProvider);
  final cache = ref.watch(_cacheProvider);
  final now = ref.watch(spacesClockProvider);
  var active = true;
  ref.onDispose(() => active = false);
  final owner = (await tokens.readSession())?.userId;
  if (!active) return null;
  if (owner == null || owner.isEmpty) {
    cache.clear();
    return null;
  }
  final api = ref.read(coreApiClientProvider);
  try {
    final result = await api.listSpaces();
    if ((await tokens.readSession())?.userId != owner || !active) return null;
    final snapshot = SpacesSnapshot(result, now());
    cache.save(owner, snapshot);
    return snapshot;
  } on DioException catch (error) {
    if (!active) return null;
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) {
      cache.clear();
      rethrow;
    }
    final temporary =
        error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        (status != null && status >= 500);
    if (!temporary) rethrow;
    if ((await tokens.readSession())?.userId != owner || !active) return null;
    final previous = cache.offline(owner);
    if (previous == null) rethrow;
    return previous;
  }
});
