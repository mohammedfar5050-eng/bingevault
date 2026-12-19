import 'package:hive_ce/hive.dart';

import '../../core/config/app_config.dart';
import '../models/sync_state.dart';

/// On-device database (Hive) – the single source of truth for the UI.
///
/// Boxes:
///  * `titles`, `sessions`, `plans` – records keyed by UUID, stored as maps in
///    the API's JSON shape plus local sync fields (`_sync`, `_local_updated_at`)
///  * `meta`          – settings, cached profile and the last sync timestamp
///  * `tvmaze_cache`  – Discover search/detail responses for offline browsing
///  * `conflict_log`  – sync conflicts and how they were resolved
class LocalStore {
  static const titles = 'titles';
  static const sessions = 'sessions';
  static const plans = 'plans';
  static const entityBoxes = [titles, sessions, plans];
  static const _meta = 'meta';
  static const _cache = 'tvmaze_cache';
  static const _conflicts = 'conflict_log';

  final Map<String, Box<dynamic>> _boxes = {};

  /// Opens every box. Call `Hive.initFlutter()` (app) or `Hive.init(path)` (tests) first.
  Future<void> open() async {
    for (final name in [...entityBoxes, _meta, _cache, _conflicts]) {
      _boxes[name] = await Hive.openBox<dynamic>(name);
    }
  }

  Box<dynamic> _box(String name) {
    final box = _boxes[name];
    if (box == null) throw StateError('LocalStore.open() has not been called');
    return box;
  }

  static Map<String, dynamic> _cast(dynamic raw) => Map<String, dynamic>.from(raw as Map);

  // ---------------------------------------------------------------- records
  List<Map<String, dynamic>> all(String entity, {bool includeDeleted = false}) => _box(entity)
      .values
      .map(_cast)
      .where((m) => includeDeleted || SyncState.parse(m[LocalKeys.sync]) != SyncState.pendingDelete)
      .toList();

  Map<String, dynamic>? get(String entity, String id) {
    final raw = _box(entity).get(id);
    return raw == null ? null : _cast(raw);
  }

  Future<void> put(String entity, Map<String, dynamic> record) => _box(entity).put(record['id'], record);

  Future<void> remove(String entity, String id) => _box(entity).delete(id);

  /// Records waiting to be pushed to the server.
  List<Map<String, dynamic>> pending(String entity) => _box(entity)
      .values
      .map(_cast)
      .where((m) => SyncState.parse(m[LocalKeys.sync]) != SyncState.synced)
      .toList();

  int get pendingCount => entityBoxes.fold(0, (sum, e) => sum + pending(e).length);

  // ------------------------------------------------------------------- meta
  T? meta<T>(String key) => _box(_meta).get(key) as T?;
  Future<void> setMeta(String key, Object? value) =>
      value == null ? _box(_meta).delete(key) : _box(_meta).put(key, value);

  String get apiBaseUrl => meta<String>('api_base_url') ?? AppConfig.defaultApiBaseUrl;
  Future<void> setApiBaseUrl(String url) => setMeta('api_base_url', url);

  String? get lastSyncAt => meta<String>('last_sync_at');
  Future<void> setLastSyncAt(String? value) => setMeta('last_sync_at', value);

  Map<String, dynamic>? get cachedUser {
    final raw = meta<dynamic>('user');
    return raw == null ? null : _cast(raw);
  }

  Future<void> setCachedUser(Map<String, dynamic>? user) => setMeta('user', user);

  // ------------------------------------------------------------------ cache
  Map<String, dynamic>? cacheGet(String key) {
    final raw = _box(_cache).get(key);
    return raw == null ? null : _cast(raw);
  }

  Future<void> cachePut(String key, Map<String, dynamic> value) => _box(_cache).put(key, value);

  // -------------------------------------------------------------- conflicts
  List<Map<String, dynamic>> get conflicts => _box(_conflicts).values.map(_cast).toList().reversed.toList();
  Future<void> addConflict(Map<String, dynamic> entry) async {
    await _box(_conflicts).add(entry);
    // Keep the log short.
    while (_box(_conflicts).length > 50) {
      await _box(_conflicts).deleteAt(0);
    }
  }

  Future<void> clearConflicts() => _box(_conflicts).clear();

  /// Removes all personal data (used on sign-out and account deletion).
  /// Settings such as the server address and theme are kept.
  Future<void> clearUserData() async {
    for (final name in [...entityBoxes, _conflicts]) {
      await _box(name).clear();
    }
    await setLastSyncAt(null);
    await setCachedUser(null);
  }
}
