import 'dart:convert';
import 'dart:io';

import 'package:bingevault/core/network/api_client.dart';
import 'package:bingevault/core/network/connectivity_service.dart';
import 'package:bingevault/data/local/local_store.dart';
import 'package:bingevault/data/models/conflict_entry.dart';
import 'package:bingevault/data/models/sync_state.dart';
import 'package:bingevault/data/models/vault_title.dart';
import 'package:bingevault/data/remote/bingevault_api.dart';
import 'package:bingevault/data/repositories/vault_repository.dart';
import 'package:bingevault/data/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A tiny in-memory imitation of the REST API so the sync engine can be
/// tested end-to-end without a real server.
class FakeServer {
  final titles = <String, Map<String, dynamic>>{};
  final requests = <String>[];
  bool offline = false;

  http.Client get client => MockClient((req) async {
        if (offline) throw http.ClientException('Connection refused');
        requests.add('${req.method} ${req.url.path}');
        final now = DateTime.now().toUtc().toIso8601String();
        final path = req.url.path;
        if (path == '/api/health') return _json({'status': 'ok'});
        if (path == '/api/sync/changes') {
          return _json({'serverTime': now, 'titles': titles.values.toList(), 'sessions': [], 'plans': []});
        }
        if (path == '/api/titles' && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          titles[body['id']] = {...body, 'version': 1, 'created_at': now, 'updated_at': now, 'deleted': false};
          return _json(titles[body['id']], 201);
        }
        final id = path.split('/').last;
        final existing = titles[id];
        if (req.method == 'PUT') {
          if (existing == null) return _json({'error': {'code': 'NOT_FOUND', 'message': 'gone'}}, 404);
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final force = req.url.queryParameters['force'] == 'true';
          if (!force && body['version'] != existing['version']) {
            return _json({'error': {'code': 'CONFLICT', 'message': 'stale', 'details': {'server': existing}}}, 409);
          }
          body.remove('version');
          titles[id] = {...existing, ...body, 'version': existing['version'] + 1, 'updated_at': now};
          return _json(titles[id]);
        }
        if (req.method == 'DELETE') {
          titles.remove(id);
          return http.Response('', 204);
        }
        return _json({'error': {'message': 'unexpected'}}, 500);
      });

  static http.Response _json(Object? body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}

void main() {
  late Directory dir;
  late LocalStore store;
  late VaultRepository vault;
  late FakeServer server;
  late ConnectivityService net;
  late SyncService sync;

  VaultTitle newTitle(String name) => VaultTitle(
        id: 'a0000000-0000-4000-8000-${name.hashCode.abs().toString().padLeft(12, '0').substring(0, 12)}',
        name: name,
        kind: TitleKind.series,
        status: WatchStatus.watching,
        totalEpisodes: 10,
        watchedEpisodes: 2,
        episodeRuntime: 40,
      );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('bv_sync');
    Hive.init(dir.path);
    store = LocalStore();
    await store.open();
    vault = VaultRepository(store);
    server = FakeServer();
    final api = BingeVaultApi(ApiClient(baseUrl: () => 'http://fake', httpClient: server.client))..token = 't';
    net = ConnectivityService(healthCheck: api.health);
    await net.refresh();
    sync = SyncService(api: api, store: store, vault: vault, connectivity: net, isSyncEnabled: () => true);
  });

  tearDown(() async {
    sync.dispose();
    net.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('offline edits stay pending and are pushed with POST once online', () async {
    server.offline = true;
    await net.refresh();
    expect(net.status, NetworkStatus.serverUnreachable);

    await vault.saveTitle(newTitle('Dark'));
    expect(store.pendingCount, 1);
    expect(await sync.sync(), isNull); // skipped while offline

    server.offline = false;
    await net.refresh();
    final report = await sync.sync();
    expect(report!.pushed, 1);
    expect(store.pendingCount, 0);
    expect(server.requests, contains('POST /api/titles'));
    expect(vault.titles().single.syncState, SyncState.synced);
    expect(vault.titles().single.version, 1);
  });

  test('a stale update is resolved last-writer-wins and logged', () async {
    final t = newTitle('Fargo');
    await vault.saveTitle(t);
    await sync.sync();

    // Another device changes the record on the server first.
    server.titles[t.id] = {
      ...server.titles[t.id]!,
      'watched_episodes': 5,
      'version': 2,
      'updated_at': DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String(),
    };
    // This device edits its older copy afterwards (newer timestamp => local wins).
    await vault.saveTitle(vault.title(t.id)!.withProgress(7));
    final report = await sync.sync();

    expect(report!.conflicts, 1);
    expect(server.titles[t.id]!['watched_episodes'], 7);
    expect(server.requests.where((r) => r == 'PUT /api/titles/${t.id}').length, 2); // 409 then forced PUT
    expect(sync.conflicts.single.resolution, ConflictResolution.localWins);
  });

  test('deleting a synced title sends DELETE and removes it locally', () async {
    final t = newTitle('Andor');
    await vault.saveTitle(t);
    await sync.sync();
    await vault.deleteTitle(t.id);
    expect(vault.titles(), isEmpty); // hidden immediately
    expect(store.pendingCount, 1); // tombstone waiting

    await sync.sync();
    expect(server.requests, contains('DELETE /api/titles/${t.id}'));
    expect(store.pendingCount, 0);
    expect(server.titles.containsKey(t.id), isFalse);
  });

  test('pull brings in records created on another device', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    server.titles['b0000000-0000-4000-8000-000000000001'] = {
      'id': 'b0000000-0000-4000-8000-000000000001',
      'name': 'Blue Eye Samurai',
      'kind': 'series',
      'status': 'planned',
      'total_episodes': 8,
      'watched_episodes': 0,
      'episode_runtime': 45,
      'version': 1,
      'created_at': now,
      'updated_at': now,
      'deleted': false,
    };
    final report = await sync.sync();
    expect(report!.pulled, 1);
    expect(vault.titles().single.name, 'Blue Eye Samurai');
    expect(store.lastSyncAt, isNotNull);
  });
}
