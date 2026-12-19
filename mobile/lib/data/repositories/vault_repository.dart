import 'package:flutter/foundation.dart';

import '../local/local_store.dart';
import '../models/binge_plan.dart';
import '../models/sync_state.dart';
import '../models/vault_title.dart';
import '../models/watch_session.dart';

/// Offline-first repository for titles, watch sessions and binge plans.
///
/// Every write goes to the local database first and is marked with a
/// [SyncState] so the UI updates instantly, with or without a connection.
/// [onLocalChange] lets the sync engine push the change when it can.
class VaultRepository extends ChangeNotifier {
  VaultRepository(this.store);

  final LocalStore store;

  /// Called after every local write (wired to SyncService.scheduleSync).
  VoidCallback? onLocalChange;

  // ------------------------------------------------------------------ reads
  List<VaultTitle> titles() => store.all(LocalStore.titles).map(VaultTitle.fromMap).toList()
    ..sort((a, b) => (b.updatedAt ?? DateTime(2100)).compareTo(a.updatedAt ?? DateTime(2100)));

  VaultTitle? title(String id) {
    final m = store.get(LocalStore.titles, id);
    if (m == null || SyncState.parse(m[LocalKeys.sync]) == SyncState.pendingDelete) return null;
    return VaultTitle.fromMap(m);
  }

  List<WatchSession> sessions({String? titleId}) => store
      .all(LocalStore.sessions)
      .map(WatchSession.fromMap)
      .where((s) => titleId == null || s.titleId == titleId)
      .toList()
    ..sort((a, b) => b.watchedOn.compareTo(a.watchedOn));

  List<BingePlan> plans() => store.all(LocalStore.plans).map(BingePlan.fromMap).toList()
    ..sort((a, b) => a.startDate.compareTo(b.startDate));

  BingePlan? planForTitle(String titleId) {
    for (final p in plans()) {
      if (p.titleId == titleId) return p;
    }
    return null;
  }

  int get pendingCount => store.pendingCount;

  // ----------------------------------------------------------------- writes
  Future<void> saveTitle(VaultTitle t) => _save(LocalStore.titles, t.toMap());
  Future<void> saveSession(WatchSession s) => _save(LocalStore.sessions, s.toMap());
  Future<void> savePlan(BingePlan p) => _save(LocalStore.plans, p.toMap());

  /// Logs a session and advances the title's progress in one step.
  Future<void> logSession(WatchSession session, {WatchSession? replacing}) async {
    final t = title(session.titleId);
    if (t != null) {
      final delta = session.episodes - (replacing?.episodes ?? 0);
      if (delta != 0) await saveTitle(t.withProgress(t.watchedEpisodes + delta));
    }
    await saveSession(session);
  }

  /// Deletes a title together with its sessions and plans.
  Future<void> deleteTitle(String id) async {
    for (final s in sessions(titleId: id)) {
      await _delete(LocalStore.sessions, s.id, notify: false);
    }
    for (final p in plans().where((p) => p.titleId == id)) {
      await _delete(LocalStore.plans, p.id, notify: false);
    }
    await _delete(LocalStore.titles, id);
  }

  /// Deletes a log entry and takes its episodes off the title's progress.
  Future<void> deleteSession(String id) async {
    final raw = store.get(LocalStore.sessions, id);
    if (raw == null) return;
    final session = WatchSession.fromMap(raw);
    final t = title(session.titleId);
    if (t != null && session.episodes > 0) {
      await _save(LocalStore.titles, t.withProgress(t.watchedEpisodes - session.episodes).toMap(), notify: false);
    }
    await _delete(LocalStore.sessions, id);
  }
  Future<void> deletePlan(String id) => _delete(LocalStore.plans, id);

  Future<void> _save(String entity, Map<String, dynamic> data, {bool notify = true}) async {
    final existing = store.get(entity, data['id'] as String);
    final now = DateTime.now().toUtc().toIso8601String();
    final SyncState state;
    if (existing == null) {
      state = SyncState.pendingCreate;
    } else {
      final current = SyncState.parse(existing[LocalKeys.sync]);
      // Still unknown to the server -> remains a create; otherwise an update.
      state = current == SyncState.pendingCreate ? SyncState.pendingCreate : SyncState.pendingUpdate;
    }
    await store.put(entity, {
      ...?existing,
      ...data,
      'version': existing?['version'] ?? 0, // keep the last server version as the PUT base
      'created_at': existing?['created_at'] ?? now,
      'updated_at': now,
      LocalKeys.sync: state.name,
      LocalKeys.localUpdatedAt: now,
      LocalKeys.syncError: null,
    });
    if (notify) _changed();
  }

  Future<void> _delete(String entity, String id, {bool notify = true}) async {
    final existing = store.get(entity, id);
    if (existing == null) return;
    if (SyncState.parse(existing[LocalKeys.sync]) == SyncState.pendingCreate) {
      await store.remove(entity, id); // never reached the server – just forget it
    } else {
      await store.put(entity, {
        ...existing,
        LocalKeys.sync: SyncState.pendingDelete.name,
        LocalKeys.localUpdatedAt: DateTime.now().toUtc().toIso8601String(),
      });
    }
    if (notify) _changed();
  }

  void _changed() {
    notifyListeners();
    onLocalChange?.call();
  }

  /// Called by the sync engine after it merged server data.
  void refreshFromSync() => notifyListeners();
}
