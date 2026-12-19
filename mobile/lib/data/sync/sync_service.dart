import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/connectivity_service.dart';
import '../local/local_store.dart';
import '../models/conflict_entry.dart';
import '../models/sync_state.dart';
import '../remote/bingevault_api.dart';
import '../repositories/vault_repository.dart';

enum SyncPhase { idle, syncing, error }

/// Summary of one sync run, shown in the Sync Center.
class SyncReport {
  SyncReport({this.pushed = 0, this.pulled = 0, this.conflicts = 0, this.failed = 0});
  int pushed;
  int pulled;
  int conflicts;
  int failed;
}

/// Two-way synchronisation between the local database and the REST API.
///
/// 1. **Push** – every local record whose `_sync` is not `synced` is sent with
///    the matching HTTP method (POST / PUT / DELETE). Parents are created before
///    children and deleted after them.
/// 2. **Pull** – `GET /api/sync/changes?since=<lastSyncAt>` returns everything
///    changed on the server (including deletions) since the last run.
///
/// Conflicts (HTTP 409, the record changed on another device) are resolved with
/// *last-writer-wins* on the modification timestamps and written to a log.
class SyncService extends ChangeNotifier {
  SyncService({
    required this.api,
    required this.store,
    required this.vault,
    required this.connectivity,
    required this.isSyncEnabled,
  }) {
    _backOnlineSub = connectivity.onBackOnline.listen((_) => sync());
    _periodic = Timer.periodic(AppConfig.periodicSync, (_) => sync());
  }

  final BingeVaultApi api;
  final LocalStore store;
  final VaultRepository vault;
  final ConnectivityService connectivity;

  /// False for guests (local-only) and when signed out.
  final bool Function() isSyncEnabled;

  /// Called when the server rejects the token (401) so the UI can sign out.
  VoidCallback? onUnauthorized;

  late final StreamSubscription<void> _backOnlineSub;
  late final Timer _periodic;
  Timer? _debounce;
  Future<SyncReport?>? _running;

  SyncPhase phase = SyncPhase.idle;
  String? lastError;
  SyncReport? lastReport;

  DateTime? get lastSyncAt => DateTime.tryParse(store.lastSyncAt ?? '')?.toLocal();
  int get pendingCount => store.pendingCount;
  List<ConflictEntry> get conflicts => store.conflicts.map(ConflictEntry.fromMap).toList();

  /// Debounced trigger used after local edits so rapid taps become one sync.
  void scheduleSync() {
    notifyListeners(); // pending count changed
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), sync);
  }

  /// Runs a full push + pull. Concurrent calls share the same run.
  Future<SyncReport?> sync() {
    if (!isSyncEnabled() || !connectivity.isOnline) return Future.value(null);
    return _running ??= _run().whenComplete(() => _running = null);
  }

  Future<SyncReport?> _run() async {
    phase = SyncPhase.syncing;
    lastError = null;
    notifyListeners();
    final report = SyncReport();
    try {
      await _push(report);
      await _pull(report);
      phase = SyncPhase.idle;
      lastReport = report;
      return report;
    } on ApiException catch (e) {
      phase = SyncPhase.error;
      lastError = e.userMessage;
      if (e.type == ApiErrorType.unauthorized) onUnauthorized?.call();
      if (e.isConnectivityProblem) unawaited(connectivity.refresh());
      return null;
    } catch (e) {
      phase = SyncPhase.error;
      lastError = 'Sync failed: $e';
      return null;
    } finally {
      vault.refreshFromSync();
      notifyListeners();
    }
  }

  // ------------------------------------------------------------------- push
  Future<void> _push(SyncReport report) async {
    const createOrder = LocalStore.entityBoxes; // titles -> sessions -> plans
    for (final entity in createOrder) {
      for (final record in store.pending(entity)) {
        final state = SyncState.parse(record[LocalKeys.sync]);
        if (state == SyncState.pendingDelete) continue;
        await _pushOne(entity, record, state, report);
      }
    }
    for (final entity in createOrder.reversed) {
      for (final record in store.pending(entity)) {
        if (SyncState.parse(record[LocalKeys.sync]) == SyncState.pendingDelete) {
          await _pushOne(entity, record, SyncState.pendingDelete, report);
        }
      }
    }
  }

  Future<void> _pushOne(String entity, Map<String, dynamic> record, SyncState state, SyncReport report) async {
    final id = record['id'] as String;
    final body = _apiBody(record);
    final sentStamp = record[LocalKeys.localUpdatedAt];
    try {
      switch (state) {
        case SyncState.pendingCreate:
          await _acceptServerCopy(entity, await api.create(entity, body), sentStamp);
        case SyncState.pendingUpdate:
          await _acceptServerCopy(
              entity, await api.update(entity, id, body, baseVersion: (record['version'] as int?) ?? 0), sentStamp);
        case SyncState.pendingDelete:
          await api.delete(entity, id);
          await store.remove(entity, id);
        case SyncState.synced:
          return;
      }
      report.pushed++;
    } on ApiException catch (e) {
      switch (e.type) {
        case ApiErrorType.conflict when state == SyncState.pendingUpdate:
          report.conflicts++;
          await _resolveConflict(entity, record, e, report);
        case ApiErrorType.notFound when state == SyncState.pendingDelete:
          await store.remove(entity, id); // already gone on the server
        case ApiErrorType.notFound when state == SyncState.pendingUpdate:
          report.conflicts++;
          await store.remove(entity, id); // deleted on another device: deletion wins
          await _logConflict(entity, record, ConflictResolution.serverDeleted);
        case ApiErrorType.validation:
          // The server will never accept this record; keep it but flag it so it is visible.
          report.failed++;
          await store.put(entity, {...record, LocalKeys.syncError: e.message});
        default:
          rethrow; // network / auth / server errors abort this run; retried later
      }
    }
  }

  /// Stores the server response unless the user edited the record again while
  /// the request was in flight – then keep the newer local edit pending.
  Future<void> _acceptServerCopy(String entity, Map<String, dynamic> server, Object? sentStamp) async {
    final local = store.get(entity, server['id'] as String);
    if (local != null && local[LocalKeys.localUpdatedAt] != sentStamp) {
      await store.put(entity, {...local, 'version': server['version'], LocalKeys.sync: SyncState.pendingUpdate.name});
    } else {
      await store.put(entity, _localFromServer(server));
    }
  }

  Future<void> _resolveConflict(String entity, Map<String, dynamic> local, ApiException e, SyncReport report) async {
    final rawServer = e.details?['server'];
    if (rawServer is! Map) return;
    final server = Map<String, dynamic>.from(rawServer);
    final localTime = DateTime.tryParse(local[LocalKeys.localUpdatedAt] as String? ?? '') ?? DateTime(1970);
    final serverTime = DateTime.tryParse(server['updated_at'] as String? ?? '') ?? DateTime(1970);

    if (localTime.isAfter(serverTime)) {
      // Local edit is newer: overwrite the server copy.
      final saved = await api.update(entity, local['id'] as String, _apiBody(local),
          baseVersion: server['version'] as int, force: true);
      await store.put(entity, _localFromServer(saved));
      report.pushed++;
      await _logConflict(entity, local, ConflictResolution.localWins);
    } else {
      await store.put(entity, _localFromServer(server));
      await _logConflict(entity, local, ConflictResolution.serverWins);
    }
  }

  // ------------------------------------------------------------------- pull
  Future<void> _pull(SyncReport report) async {
    final changes = await api.changes(store.lastSyncAt);
    for (final entity in LocalStore.entityBoxes) {
      for (final raw in (changes[entity] as List? ?? const [])) {
        final server = Map<String, dynamic>.from(raw as Map);
        final id = server['id'] as String;
        final local = store.get(entity, id);
        // Local edits that have not been pushed yet take priority; they will be
        // pushed (and conflict-checked) on the next run.
        if (local != null && SyncState.parse(local[LocalKeys.sync]) != SyncState.synced) continue;
        if (server['deleted'] == true) {
          if (local != null) await store.remove(entity, id);
        } else {
          await store.put(entity, _localFromServer(server));
        }
        report.pulled++;
      }
    }
    await store.setLastSyncAt(changes['serverTime'] as String?);
  }

  // ---------------------------------------------------------------- helpers
  static Map<String, dynamic> _apiBody(Map<String, dynamic> record) => {
        for (final e in record.entries)
          if (!e.key.startsWith('_') && !const {'version', 'created_at', 'updated_at', 'deleted'}.contains(e.key))
            e.key: e.value,
      };

  static Map<String, dynamic> _localFromServer(Map<String, dynamic> server) => {
        ...server..remove('deleted'),
        LocalKeys.sync: SyncState.synced.name,
        LocalKeys.localUpdatedAt: server['updated_at'],
        LocalKeys.syncError: null,
      };

  Future<void> _logConflict(String entity, Map<String, dynamic> record, ConflictResolution resolution) async {
    var label = (record['name'] ?? '') as String;
    if (label.isEmpty) {
      final titleId = record['title_id'] as String?;
      final title = titleId == null ? null : store.get(LocalStore.titles, titleId);
      final kind = entity == LocalStore.sessions ? 'Watch session' : 'Binge plan';
      label = title == null ? kind : '$kind · ${title['name']}';
    }
    await store.addConflict(ConflictEntry(
      entity: entity,
      recordId: record['id'] as String,
      label: label,
      resolution: resolution,
      at: DateTime.now(),
    ).toMap());
  }

  Future<void> clearConflicts() async {
    await store.clearConflicts();
    notifyListeners();
  }

  @override
  void dispose() {
    _backOnlineSub.cancel();
    _periodic.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
