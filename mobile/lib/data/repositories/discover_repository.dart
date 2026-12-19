import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../local/local_store.dart';
import '../models/tv_show.dart';
import '../remote/tvmaze_api.dart';

/// Result wrapper that tells the UI whether data came from the offline cache.
class CachedResult<T> {
  const CachedResult(this.data, {this.fromCache = false, this.cachedAt});
  final T data;
  final bool fromCache;
  final DateTime? cachedAt;
}

/// TVmaze search with a network-first, cache-fallback strategy so previously
/// searched shows can still be browsed (and added to the vault) offline.
class DiscoverRepository {
  DiscoverRepository({required this.api, required this.store});

  final TvmazeApi api;
  final LocalStore store;

  static String _key(String q) => 'search:${q.trim().toLowerCase()}';

  Future<CachedResult<List<TvShow>>> search(String query, {required bool online}) async {
    final key = _key(query);
    final cached = store.cacheGet(key);
    final cachedAt = DateTime.tryParse(cached?['at'] as String? ?? '');
    List<TvShow> fromCache() =>
        ((cached!['items'] as List).map((e) => TvShow.fromCache(Map<String, dynamic>.from(e as Map)))).toList();

    // Fresh cache: skip the network entirely.
    if (cached != null && cachedAt != null && DateTime.now().difference(cachedAt) < AppConfig.discoverCacheTtl) {
      return CachedResult(fromCache(), fromCache: true, cachedAt: cachedAt);
    }
    if (online) {
      try {
        final shows = await api.search(query);
        await store.cachePut(key, {
          'at': DateTime.now().toIso8601String(),
          'items': shows.map((s) => s.toCache()).toList(),
        });
        await _rememberQuery(query);
        return CachedResult(shows);
      } on ApiException catch (e) {
        if (cached == null) rethrow;
        if (!e.isConnectivityProblem && e.type != ApiErrorType.server) rethrow;
      }
    }
    if (cached != null) return CachedResult(fromCache(), fromCache: true, cachedAt: cachedAt);
    throw ApiException(ApiErrorType.network, 'No connection and no saved results for "$query"');
  }

  Future<TvShow> details(TvShow show, {required bool online}) async {
    final key = 'show:${show.id}';
    if (online) {
      try {
        final full = await api.show(show.id);
        await store.cachePut(key, full.toCache());
        return full;
      } on ApiException {
        // fall through to cache
      }
    }
    final cached = store.cacheGet(key);
    return cached == null ? show : TvShow.fromCache(cached);
  }

  List<String> get recentQueries => List<String>.from(store.meta<List>('recent_queries') ?? const []);

  Future<void> _rememberQuery(String q) async {
    final list = recentQueries..removeWhere((e) => e.toLowerCase() == q.trim().toLowerCase());
    list.insert(0, q.trim());
    await store.setMeta('recent_queries', list.take(8).toList());
  }
}
